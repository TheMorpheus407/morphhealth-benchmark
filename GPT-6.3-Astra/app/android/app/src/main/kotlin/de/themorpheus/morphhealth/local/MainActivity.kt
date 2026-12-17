package de.themorpheus.morphhealth.local

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.KeyStore
import java.util.concurrent.Executors
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

class MainActivity : FlutterActivity() {
    private val alias = "mh.local.v1"
    private val file by lazy { AtomicFile(File(noBackupFilesDir, "journal.mh")) }
    private val keystore by lazy { KeyStore.getInstance("AndroidKeyStore").apply { load(null) } }
    private val maxBytes = 32 * 1024 * 1024
    private data class Request(val result: MethodChannel.Result, val pass: String?, val bytes: ByteArray?)
    private var pending: Request? = null

    companion object {
        private const val PICK = 7420
        private val executor = Executors.newSingleThreadExecutor()
    }

    private fun key(create: Boolean): SecretKey {
        val old = keystore.getKey(alias, null) as SecretKey?
        if (old != null) return old
        check(create)
        val params = KeyGenParameterSpec.Builder(alias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256).build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            .apply { init(params) }.generateKey()
    }

    private fun hasFile() = file.baseFile.exists() || File(file.baseFile.path + ".bak").exists()

    private fun save(plain: ByteArray) {
        require(plain.size <= maxBytes)
        val encrypted = Vault.store(key(true), plain)
        val stream = file.startWrite()
        try {
            stream.write(encrypted)
            stream.fd.sync()
            file.finishWrite(stream)
        } catch (e: Exception) {
            file.failWrite(stream)
            throw e
        }
    }

    private fun runTask(result: MethodChannel.Result, task: () -> Any?) {
        executor.execute {
            try {
                val value = task()
                runOnUiThread { result.success(value) }
            } catch (_: Exception) {
                runOnUiThread { result.error("unavailable", null, null) }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "morphhealth/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "load" -> runTask(result) {
                        if (hasFile()) Vault.load(key(false), file.readFully()) else null
                    }
                    "save" -> runTask(result) {
                        save(call.arguments as ByteArray)
                        true
                    }
                    "erase" -> runTask(result) {
                        file.delete()
                        check(!hasFile())
                        keystore.deleteEntry(alias)
                        true
                    }
                    "document" -> {
                        if (pending != null) {
                            result.error("busy", null, null)
                        } else {
                            val pass = call.argument<String>("pass")
                            val bytes = call.argument<ByteArray>("bytes")
                            val intent = if (bytes == null) {
                                Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                            } else {
                                val name = if (pass == null) "morphhealth.json" else "morphhealth.mhb"
                                Intent(Intent.ACTION_CREATE_DOCUMENT)
                                    .setType(if (pass == null) "application/json" else "application/octet-stream")
                                    .putExtra(Intent.EXTRA_TITLE, name)
                            }
                            pending = Request(result, pass, bytes)
                            try {
                                startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), PICK)
                            } catch (_: Exception) {
                                pending = null
                                result.error("picker", null, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun readDocument(uri: Uri): ByteArray {
        require(uri.scheme == "content")
        val out = ByteArrayOutputStream()
        requireNotNull(contentResolver.openInputStream(uri)).use { input ->
            val buffer = ByteArray(32768)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                require(out.size() + n <= maxBytes + 48)
                out.write(buffer, 0, n)
            }
        }
        return out.toByteArray()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val r = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            r.result.success(null)
            return
        }
        runTask(r.result) {
            require(uri.scheme == "content")
            if (r.bytes == null) {
                val bytes = readDocument(uri)
                if (r.pass == null) bytes else Vault.restore(r.pass, bytes)
            } else {
                val bytes = if (r.pass == null) r.bytes else Vault.protect(r.pass, r.bytes)
                requireNotNull(contentResolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                ByteArray(0)
            }
        }
    }
}
