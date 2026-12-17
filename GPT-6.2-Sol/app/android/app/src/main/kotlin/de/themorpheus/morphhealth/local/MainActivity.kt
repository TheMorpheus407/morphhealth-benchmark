package de.themorpheus.morphhealth.local

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.KeyStore
import java.security.SecureRandom
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var pendingDocument: PendingDocument? = null

    private data class PendingDocument(
        val result: MethodChannel.Result,
        val bytes: ByteArray?
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 29) window.isNavigationBarContrastEnforced = false
        if (Build.VERSION.SDK_INT >= 33) setRecentsScreenshotEnabled(false)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "morphhealth/local")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openStore" -> work(result) { openStore() }
                    "openDocument" -> chooseDocument(result, null, null, null)
                    "createDocument" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val name = call.argument<String>("name")
                        val mime = call.argument<String>("mime")
                        if (bytes == null || bytes.size > maxDocumentBytes || name == null || mime == null) {
                            result.error("document", null, null)
                        } else {
                            chooseDocument(result, bytes, name, mime)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun openStore(): Map<String, Any> {
        val directory = File(noBackupFilesDir, "health")
        check(directory.isDirectory || directory.mkdirs())
        val wrapped = AtomicFile(File(noBackupFilesDir, "health-key-v1"))
        val keys = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = try {
            wrapped.readFully()
        } catch (missing: java.io.FileNotFoundException) {
            if (wrapped.baseFile.exists() || File(directory, "morphhealth.store").exists()) throw missing
            null
        }
        val key = if (existing != null) {
            require(existing.size == 60)
            val kek = keys.getKey(keyAlias, null) as SecretKey
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, kek, GCMParameterSpec(128, existing, 0, 12))
            cipher.doFinal(existing, 12, existing.size - 12)
        } else {
            val kek = keys.getKey(keyAlias, null) as? SecretKey ?: generateKek()
            val raw = ByteArray(32).also { SecureRandom().nextBytes(it) }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, kek)
            val stream = wrapped.startWrite()
            try {
                stream.write(cipher.iv + cipher.doFinal(raw))
                wrapped.finishWrite(stream)
            } catch (error: Exception) {
                wrapped.failWrite(stream)
                raw.fill(0)
                throw error
            }
            raw
        }
        return mapOf("path" to directory.absolutePath, "key" to key)
    }

    private fun generateKek(): SecretKey {
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(
            KeyGenParameterSpec.Builder(
                keyAlias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
            )
                .setKeySize(256)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build()
        )
        return generator.generateKey()
    }

    private fun chooseDocument(
        result: MethodChannel.Result,
        bytes: ByteArray?,
        name: String?,
        mime: String?
    ) {
        if (pendingDocument != null) {
            result.error("document", null, null)
            return
        }
        val intent = Intent(if (bytes == null) Intent.ACTION_OPEN_DOCUMENT else Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(mime ?: "*/*")
        if (name != null) intent.putExtra(Intent.EXTRA_TITLE, name)
        pendingDocument = PendingDocument(result, bytes)
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, documentRequest)
        } catch (error: Exception) {
            pendingDocument = null
            result.error("document", null, null)
        }
    }

    @Deprecated("The result is delivered by the Android Storage Access Framework.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != documentRequest) return
        val document = pendingDocument ?: return
        pendingDocument = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            document.result.success(null)
            return
        }
        work(document.result) {
            val bytes = document.bytes
            if (bytes == null) {
                readDocument(uri)
            } else {
                val stream = checkNotNull(contentResolver.openOutputStream(uri, "wt"))
                stream.use { it.write(bytes) }
                true
            }
        }
    }

    private fun readDocument(uri: Uri): ByteArray {
        val output = ByteArrayOutputStream()
        checkNotNull(contentResolver.openInputStream(uri)).use { input ->
            val buffer = ByteArray(16 * 1024)
            while (true) {
                val size = input.read(buffer)
                if (size < 0) break
                require(output.size() + size <= maxDocumentBytes)
                output.write(buffer, 0, size)
            }
        }
        return output.toByteArray()
    }

    private fun work(result: MethodChannel.Result, run: () -> Any) {
        worker.execute {
            try {
                val value = run()
                runOnUiThread { result.success(value) }
            } catch (error: Exception) {
                runOnUiThread { result.error("local_io", null, null) }
            }
        }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }

    companion object {
        private const val keyAlias = "morphhealth-wrap-v1"
        private const val documentRequest = 1907
        private const val maxDocumentBytes = 64 * 1024 * 1024
    }
}
