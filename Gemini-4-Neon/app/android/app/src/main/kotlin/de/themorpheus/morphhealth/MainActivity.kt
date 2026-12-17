package de.themorpheus.morphhealth

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.net.URL
import java.security.KeyStore
import java.security.SecureRandom
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.net.ssl.HttpsURLConnection

class MainActivity : FlutterActivity() {
    companion object {
        private const val PLATFORM_CHANNEL = "de.themorpheus.morphhealth/platform"
        private const val KEYSTORE_PROVIDER = "AndroidKeyStore"
        private const val KEY_ALIAS = "de.themorpheus.morphhealth.vault_kek_v1"
        private const val WRAPPED_KEY_FILENAME = "vault_master_key.wrapped"
        private const val GCM_IV_LENGTH = 12
        private const val GCM_TAG_BITS = 128
        private const val REQ_CREATE_DOCUMENT = 4101
        private const val REQ_OPEN_DOCUMENT = 4102
    }

    private val ioExecutor = Executors.newCachedThreadPool()
    private var pendingCreateResult: MethodChannel.Result? = null
    private var pendingCreateBytes: ByteArray? = null
    private var pendingOpenResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PLATFORM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getVaultInfo" -> {
                        ioExecutor.execute {
                            try {
                                val vaultDir = File(filesDir, "vault")
                                if (!vaultDir.exists()) {
                                    vaultDir.mkdirs()
                                }
                                val key = getOrCreateMasterKey()
                                runOnUiThread {
                                    result.success(
                                        mapOf(
                                            "dataDir" to vaultDir.absolutePath,
                                            "key" to key
                                        )
                                    )
                                }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("KEYSTORE_ERROR", e.message, null)
                                }
                            }
                        }
                    }

                    "rotateMasterKey" -> {
                        ioExecutor.execute {
                            try {
                                val newKey = rotateMasterKey()
                                runOnUiThread {
                                    result.success(newKey)
                                }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("KEYSTORE_ROTATE_ERROR", e.message, null)
                                }
                            }
                        }
                    }

                    "createDocument" -> {
                        val suggestedName = call.argument<String>("suggestedName") ?: "morphhealth.json"
                        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null) {
                            result.error("INVALID_ARGS", "bytes required", null)
                            return@setMethodCallHandler
                        }
                        if (pendingCreateResult != null) {
                            result.error("BUSY", "Another document save is in progress", null)
                            return@setMethodCallHandler
                        }
                        pendingCreateResult = result
                        pendingCreateBytes = bytes
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = mimeType
                            putExtra(Intent.EXTRA_TITLE, suggestedName)
                        }
                        try {
                            startActivityForResult(intent, REQ_CREATE_DOCUMENT)
                        } catch (e: Exception) {
                            pendingCreateResult = null
                            pendingCreateBytes = null
                            result.error("SAF_UNAVAILABLE", e.message, null)
                        }
                    }

                    "openDocument" -> {
                        val mimeTypes = call.argument<List<String>>("mimeTypes")
                        if (pendingOpenResult != null) {
                            result.error("BUSY", "Another document picker is in progress", null)
                            return@setMethodCallHandler
                        }
                        pendingOpenResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            if (!mimeTypes.isNullOrEmpty()) {
                                putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
                            }
                        }
                        try {
                            startActivityForResult(intent, REQ_OPEN_DOCUMENT)
                        } catch (e: Exception) {
                            pendingOpenResult = null
                            result.error("SAF_UNAVAILABLE", e.message, null)
                        }
                    }

                    "httpsGet" -> {
                        val urlString = call.argument<String>("url")
                        val headers = call.argument<Map<String, String>>("headers") ?: emptyMap()
                        val timeoutMs = call.argument<Int>("timeoutMs") ?: 15000
                        if (urlString == null) {
                            result.error("INVALID_ARGS", "url required", null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            try {
                                val parsed = URL(urlString)
                                if (parsed.protocol != "https") {
                                    runOnUiThread {
                                        result.error("HTTPS_ONLY", "Only HTTPS URLs are permitted", null)
                                    }
                                    return@execute
                                }
                                val conn = (parsed.openConnection() as HttpsURLConnection).apply {
                                    requestMethod = "GET"
                                    connectTimeout = timeoutMs
                                    readTimeout = timeoutMs
                                    instanceFollowRedirects = true
                                    useCaches = false
                                    for ((k, v) in headers) {
                                        setRequestProperty(k, v)
                                    }
                                }
                                try {
                                    val statusCode = conn.responseCode
                                    val stream = if (statusCode in 200..399) {
                                        conn.inputStream
                                    } else {
                                        conn.errorStream
                                    }
                                    val bodyBytes = stream?.use { it.readBytes() } ?: ByteArray(0)
                                    val body = String(bodyBytes, Charsets.UTF_8)
                                    runOnUiThread {
                                        result.success(
                                            mapOf(
                                                "statusCode" to statusCode,
                                                "body" to body
                                            )
                                        )
                                    }
                                } finally {
                                    conn.disconnect()
                                }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("HTTP_ERROR", "${e.javaClass.simpleName}: ${e.message}", null)
                                }
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQ_CREATE_DOCUMENT -> {
                val res = pendingCreateResult
                val bytes = pendingCreateBytes
                pendingCreateResult = null
                pendingCreateBytes = null
                if (res == null) return
                if (resultCode != Activity.RESULT_OK || data?.data == null || bytes == null) {
                    res.success(null)
                    return
                }
                val uri = data.data!!
                ioExecutor.execute {
                    try {
                        contentResolver.openOutputStream(uri, "wt")?.use { out ->
                            out.write(bytes)
                            out.flush()
                        } ?: throw IllegalStateException("Unable to open output stream")
                        val displayName = resolveDisplayName(uri)
                        runOnUiThread {
                            res.success(
                                mapOf(
                                    "uri" to uri.toString(),
                                    "name" to displayName
                                )
                            )
                        }
                    } catch (e: Exception) {
                        runOnUiThread {
                            res.error("WRITE_ERROR", e.message, null)
                        }
                    }
                }
            }

            REQ_OPEN_DOCUMENT -> {
                val res = pendingOpenResult
                pendingOpenResult = null
                if (res == null) return
                if (resultCode != Activity.RESULT_OK || data?.data == null) {
                    res.success(null)
                    return
                }
                val uri = data.data!!
                ioExecutor.execute {
                    try {
                        val buffer = ByteArrayOutputStream()
                        contentResolver.openInputStream(uri)?.use { input ->
                            val chunk = ByteArray(16384)
                            var total = 0
                            val maxBytes = 64 * 1024 * 1024 // 64 MiB safety cap
                            while (true) {
                                val read = input.read(chunk)
                                if (read <= 0) break
                                total += read
                                if (total > maxBytes) {
                                    throw IllegalStateException("File exceeds maximum allowed size (64 MiB)")
                                }
                                buffer.write(chunk, 0, read)
                            }
                        } ?: throw IllegalStateException("Unable to open input stream")
                        val displayName = resolveDisplayName(uri)
                        runOnUiThread {
                            res.success(
                                mapOf(
                                    "uri" to uri.toString(),
                                    "name" to displayName,
                                    "bytes" to buffer.toByteArray()
                                )
                            )
                        }
                    } catch (e: Exception) {
                        runOnUiThread {
                            res.error("READ_ERROR", e.message, null)
                        }
                    }
                }
            }
        }
    }

    private fun resolveDisplayName(uri: Uri): String {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) {
                    val name = cursor.getString(idx)
                    if (!name.isNullOrBlank()) return name
                }
            }
        }
        return uri.lastPathSegment ?: "document"
    }

    @Synchronized
    private fun getOrCreateMasterKey(): ByteArray {
        val wrappedFile = File(noBackupFilesDir, WRAPPED_KEY_FILENAME)
        val kek = getOrCreateKeystoreKek()
        if (wrappedFile.exists()) {
            val blob = wrappedFile.readBytes()
            if (blob.size <= GCM_IV_LENGTH + 16) {
                throw IllegalStateException("Corrupted wrapped master key blob")
            }
            val iv = blob.copyOfRange(0, GCM_IV_LENGTH)
            val ciphertext = blob.copyOfRange(GCM_IV_LENGTH, blob.size)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, kek, GCMParameterSpec(GCM_TAG_BITS, iv))
            val key = cipher.doFinal(ciphertext)
            if (key.size != 32) {
                throw IllegalStateException("Unwrapped master key has unexpected length ${key.size}")
            }
            return key
        }
        val freshKey = ByteArray(32)
        SecureRandom().nextBytes(freshKey)
        wrapAndPersistKey(kek, freshKey, wrappedFile)
        return freshKey
    }

    @Synchronized
    private fun rotateMasterKey(): ByteArray {
        val wrappedFile = File(noBackupFilesDir, WRAPPED_KEY_FILENAME)
        if (wrappedFile.exists()) {
            try {
                val zeros = ByteArray(wrappedFile.length().toInt().coerceAtLeast(64))
                wrappedFile.writeBytes(zeros)
            } catch (_: Exception) {
            }
            wrappedFile.delete()
        }
        val keyStore = KeyStore.getInstance(KEYSTORE_PROVIDER).apply { load(null) }
        if (keyStore.containsAlias(KEY_ALIAS)) {
            keyStore.deleteEntry(KEY_ALIAS)
        }
        return getOrCreateMasterKey()
    }

    private fun wrapAndPersistKey(kek: SecretKey, rawKey: ByteArray, dest: File) {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, kek)
        val iv = cipher.iv
        if (iv.size != GCM_IV_LENGTH) {
            throw IllegalStateException("Unexpected Keystore GCM IV length ${iv.size}")
        }
        val ciphertext = cipher.doFinal(rawKey)
        val tmp = File(dest.parentFile, "${dest.name}.tmp")
        tmp.outputStream().use { out ->
            out.write(iv)
            out.write(ciphertext)
            out.fd.sync()
        }
        if (!tmp.renameTo(dest)) {
            dest.writeBytes(iv + ciphertext)
            tmp.delete()
        }
    }

    private fun getOrCreateKeystoreKek(): SecretKey {
        val keyStore = KeyStore.getInstance(KEYSTORE_PROVIDER).apply { load(null) }
        val existing = keyStore.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val keyGenerator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE_PROVIDER)
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setRandomizedEncryptionRequired(true)
            .build()
        keyGenerator.init(spec)
        return keyGenerator.generateKey()
    }

    override fun onDestroy() {
        super.onDestroy()
        ioExecutor.shutdown()
    }
}
