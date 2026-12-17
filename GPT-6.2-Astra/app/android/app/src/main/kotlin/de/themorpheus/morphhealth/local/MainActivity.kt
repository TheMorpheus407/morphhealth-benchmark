package de.themorpheus.morphhealth.local

import android.app.Activity
import android.content.Intent
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream
import java.security.KeyStore
import java.util.concurrent.Executors
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val vault by lazy { AtomicFile(File(noBackupFilesDir, "journal.mhl")) }
    private val alias = "MorphHealth.local.v1"
    private var pending: Pair<MethodCall, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "de.themorpheus.morphhealth/vault")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "load" -> background(result) {
                        val bytes = try {
                            vault.openRead().use { boundedRead(it) }
                        } catch (e: FileNotFoundException) {
                            if (vault.baseFile.exists() || File(vault.baseFile.path + ".bak").exists()) throw e
                            return@background null
                        }
                        String(VaultFormat.openLocal(bytes, localKey(false)), Charsets.UTF_8)
                    }
                    "save" -> background(result) {
                        val plain = requireNotNull(call.argument<String>("document")).toByteArray(Charsets.UTF_8)
                        val encrypted = try {
                            VaultFormat.sealLocal(plain, localKey(true))
                        } finally {
                            plain.fill(0)
                        }
                        val stream = vault.startWrite()
                        try {
                            stream.write(encrypted)
                            vault.finishWrite(stream)
                        } catch (e: Exception) {
                            vault.failWrite(stream)
                            throw e
                        }
                        null
                    }
                    "createDocument", "openDocument" -> pick(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun localKey(create: Boolean): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getKey(alias, null)
        if (existing != null) return existing as SecretKey
        if (!create) throw IOException("Missing local key")
        val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setKeySize(256)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(spec)
            generateKey()
        }
    }

    private fun pick(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "File selection in progress", null)
            return
        }
        val write = call.method == "createDocument"
        val backup = call.argument<Boolean>("backup") == true
        val intent = Intent(if (write) Intent.ACTION_CREATE_DOCUMENT else Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
        intent.type = if (!write) "*/*" else if (backup) "application/octet-stream" else "application/json"
        if (write) intent.putExtra(Intent.EXTRA_TITLE, if (backup) "morphhealth.mhb" else "morphhealth.json")
        pending = Pair(call, result)
        try {
            startActivityForResult(intent, 1741)
        } catch (e: Exception) {
            pending = null
            result.error("picker", "Document picker unavailable", null)
        }
    }

    @Deprecated("Used by the Android document picker")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 1741) return
        val (call, result) = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        background(result) {
            val phrase = call.argument<String>("phrase")?.toCharArray()
            try {
                if (call.method == "createDocument") {
                    val raw = requireNotNull(call.argument<String>("document")).toByteArray(Charsets.UTF_8)
                    val bytes = if (phrase == null) raw else VaultFormat.sealBackup(raw, phrase)
                    try {
                        require(bytes.size <= VaultFormat.FILE_LIMIT)
                        requireNotNull(contentResolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                    } finally {
                        raw.fill(0)
                    }
                    true
                } else {
                    val bytes = requireNotNull(contentResolver.openInputStream(uri)).use { boundedRead(it) }
                    val raw = if (phrase == null) bytes else VaultFormat.openBackup(bytes, phrase)
                    try {
                        // Reject malformed UTF-8 instead of quietly replacing corrupt text.
                        Charsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(raw)).toString()
                    } finally {
                        raw.fill(0)
                    }
                }
            } finally {
                phrase?.fill('\u0000')
            }
        }
    }

    private fun boundedRead(stream: InputStream): ByteArray {
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(16384)
        while (true) {
            val count = stream.read(buffer)
            if (count < 0) break
            if (output.size().toLong() + count > VaultFormat.FILE_LIMIT) throw IOException("Document too large")
            output.write(buffer, 0, count)
        }
        return output.toByteArray()
    }

    private fun background(result: MethodChannel.Result, action: () -> Any?) {
        worker.execute {
            try {
                val value = action()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                // Avoid propagating filenames, document contents or entered secrets into logs.
                runOnUiThread { result.error("vault", "Unable to process document", null) }
            }
        }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
