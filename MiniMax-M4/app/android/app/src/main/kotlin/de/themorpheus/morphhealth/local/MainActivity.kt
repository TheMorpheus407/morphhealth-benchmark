package de.themorpheus.morphhealth.local

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.security.KeyStore
import java.security.SecureRandom
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Hauptaktivität von MorphHealth.
 *
 * Die Aktivität enthält keine Fachlogik. Sie stellt über einen MethodChannel
 * ausschließlich drei Dinge bereit, die Dart nicht selbst erledigen kann:
 *
 * 1. das private Datenverzeichnis der Installation,
 * 2. den Datenschlüssel, der mit einem Schlüssel des Android Keystore
 *    verschlüsselt („wrapped“) abgelegt wird,
 * 3. die Dokumentauswahl des Storage Access Framework für Export, Import,
 *    Sicherung und Wiederherstellung.
 *
 * Der Datenschlüssel liegt niemals im Klartext auf dem Dateisystem. Er wird
 * nur im Arbeitsspeicher des Prozesses gehalten und als Bytefeld an Dart
 * übergeben.
 */
class MainActivity : FlutterActivity() {

    private val executor = Executors.newSingleThreadExecutor()
    private var pendingPicker: PendingPicker? = null

    private class PendingPicker(
        val result: MethodChannel.Result,
        val kind: Int,
        val bytes: ByteArray?,
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result -> handle(call, result) }
    }

    override fun onDestroy() {
        pendingPicker?.result?.success(null)
        pendingPicker = null
        executor.shutdown()
        super.onDestroy()
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "dataDirectory" -> runAsync(result) { dataDirectory().absolutePath }

            "loadOrCreateDataKey" -> runAsync(result) { loadOrCreateDataKey() }

            "resetDataKey" -> runAsync(result) {
                val deleteJournal = call.argument<Boolean>("delete_journal") ?: false
                resetDataKey(deleteJournal)
            }

            "storageInfo" -> runAsync(result) { storageInfo() }

            "readDocument" -> startPicker(
                result = result,
                kind = KIND_READ,
                intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    val mimeTypes = call.argument<List<String>>("mime_types")
                        ?: listOf("*/*")
                    type = mimeTypes.firstOrNull() ?: "*/*"
                    putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
                },
                bytes = null,
            )

            "writeDocument" -> {
                val name = call.argument<String>("name")
                val mimeType = call.argument<String>("mime_type") ?: "application/octet-stream"
                val bytes = call.argument<ByteArray>("bytes")
                if (name.isNullOrEmpty() || bytes == null) {
                    result.error("usage_error", "name und bytes sind erforderlich.", null)
                    return
                }
                if (bytes.size > MAX_DOCUMENT_BYTES) {
                    result.error(
                        "document_too_large",
                        "Das Dokument ist größer als $MAX_DOCUMENT_BYTES Byte.",
                        null,
                    )
                    return
                }
                startPicker(
                    result = result,
                    kind = KIND_WRITE,
                    intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = mimeType
                        putExtra(Intent.EXTRA_TITLE, name)
                    },
                    bytes = bytes,
                )
            }

            else -> result.error("unknown_method", "Unbekannte Methode: ${call.method}", null)
        }
    }

    private fun startPicker(
        result: MethodChannel.Result,
        kind: Int,
        intent: Intent,
        bytes: ByteArray?,
    ) {
        if (pendingPicker != null) {
            result.error("busy", "Es ist bereits eine Dokumentauswahl geöffnet.", null)
            return
        }
        val requestCode = if (kind == KIND_READ) REQUEST_READ else REQUEST_WRITE
        if (intent.resolveActivity(packageManager) == null) {
            result.error("no_picker", "Auf dem Gerät ist keine Dokumentauswahl verfügbar.", null)
            return
        }
        pendingPicker = PendingPicker(result, kind, bytes)
        try {
            startActivityForResult(intent, requestCode)
        } catch (error: Exception) {
            pendingPicker = null
            result.error("io_error", "Die Dokumentauswahl konnte nicht gestartet werden.", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_READ && requestCode != REQUEST_WRITE) return
        val pending = pendingPicker ?: return
        pendingPicker = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending.result.success(null)
            return
        }
        if (pending.kind == KIND_READ) {
            runAsync(pending.result) { readDocument(uri) }
        } else {
            val bytes = pending.bytes ?: ByteArray(0)
            runAsync(pending.result) { writeDocument(uri, bytes) }
        }
    }

    // ------------------------------------------------------------- Dateien

    private fun dataDirectory(): File {
        val directory = File(filesDir, DATA_DIR_NAME)
        if (!directory.exists() && !directory.mkdirs()) {
            throw BridgeException("io_error", "Das Datenverzeichnis konnte nicht angelegt werden.")
        }
        return directory
    }

    private fun keyWrapFile(): File = File(filesDir, KEY_WRAP_FILE_NAME)

    private fun journalExists(): Boolean = File(dataDirectory(), JOURNAL_FILE_NAME).exists()

    /**
     * Lädt den Datenschlüssel oder erzeugt ihn beim ersten Start.
     *
     * Fehlt die Schlüsseldatei, obwohl bereits ein Journal existiert, wird
     * kein neuer Schlüssel erzeugt: der vorhandene Bestand wäre sonst nicht
     * mehr lesbar. Die App zeigt in diesem Fall einen Fehlerbildschirm mit der
     * Möglichkeit, bewusst neu zu beginnen.
     */
    private fun loadOrCreateDataKey(): ByteArray {
        val file = keyWrapFile()
        if (!file.exists()) {
            if (journalExists()) {
                throw BridgeException(
                    "key_missing",
                    "Der Datenschlüssel fehlt, obwohl ein Datenbestand vorhanden ist.",
                )
            }
            return createNewDataKey()
        }
        val envelope = try {
            JSONObject(file.readText(Charsets.UTF_8))
        } catch (error: Exception) {
            throw BridgeException("key_unwrap_failed", "Die Schlüsseldatei ist beschädigt.")
        }
        val keystoreKey = loadKeystoreKey()
            ?: throw BridgeException(
                "key_unavailable",
                "Der Schlüssel des Android Keystore ist nicht verfügbar.",
            )
        val nonce = decodeBase64(envelope, "nonce")
        val ciphertext = decodeBase64(envelope, "ciphertext")
        return try {
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.DECRYPT_MODE, keystoreKey, GCMParameterSpec(GCM_TAG_BITS, nonce))
            cipher.updateAAD(KEY_WRAP_AAD.toByteArray(Charsets.UTF_8))
            val dek = cipher.doFinal(ciphertext)
            if (dek.size != DEK_LENGTH) {
                throw BridgeException("key_unwrap_failed", "Der Datenschlüssel hat eine unerwartete Länge.")
            }
            dek
        } catch (error: BridgeException) {
            throw error
        } catch (error: Exception) {
            throw BridgeException(
                "key_unwrap_failed",
                "Der Datenschlüssel konnte nicht entschlüsselt werden.",
            )
        }
    }

    /**
     * Vernichtet den bisherigen Datenschlüssel und erzeugt einen neuen.
     *
     * Mit [deleteJournal] wird zusätzlich der vorhandene Datenbestand
     * entfernt. Dieser Weg wird nur nach ausdrücklicher Bestätigung der
     * Nutzerin oder des Nutzers verwendet.
     */
    private fun resetDataKey(deleteJournal: Boolean): ByteArray {
        if (deleteJournal) {
            dataDirectory().listFiles()?.forEach { child ->
                if (child.isFile) {
                    child.delete()
                }
            }
        }
        try {
            val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
            if (keyStore.containsAlias(KEY_ALIAS)) {
                keyStore.deleteEntry(KEY_ALIAS)
            }
        } catch (_: Exception) {
            // Ein nicht vorhandener oder nicht löschbarer Eintrag ist kein
            // Hindernis: der neue Schlüssel wird ohnehin neu erzeugt.
        }
        keyWrapFile().delete()
        return createNewDataKey()
    }

    private fun createNewDataKey(): ByteArray {
        val dek = ByteArray(DEK_LENGTH)
        SecureRandom().nextBytes(dek)
        val keystoreKey = loadKeystoreKey() ?: generateKeystoreKey()
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, keystoreKey)
        cipher.updateAAD(KEY_WRAP_AAD.toByteArray(Charsets.UTF_8))
        val ciphertext = cipher.doFinal(dek)
        val envelope = JSONObject().apply {
            put("format", KEY_WRAP_FORMAT)
            put("version", 1)
            put("cipher", "aes-256-gcm")
            put("keystore", ANDROID_KEYSTORE)
            put("alias", KEY_ALIAS)
            put("aad", KEY_WRAP_AAD)
            put("nonce", Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
            put("ciphertext", Base64.encodeToString(ciphertext, Base64.NO_WRAP))
            put("created_at", utcNow())
        }
        val file = keyWrapFile()
        val temp = File(file.parentFile, file.name + ".tmp")
        FileOutputStream(temp).use { stream ->
            stream.write(envelope.toString().toByteArray(Charsets.UTF_8))
            stream.flush()
            stream.fd.sync()
        }
        if (!temp.renameTo(file)) {
            temp.copyTo(file, overwrite = true)
            temp.delete()
        }
        return dek
    }

    private fun loadKeystoreKey(): SecretKey? {
        return try {
            val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
            keyStore.getKey(KEY_ALIAS, null) as? SecretKey
        } catch (error: Exception) {
            null
        }
    }

    private fun generateKeystoreKey(): SecretKey {
        try {
            val generator = KeyGenerator.getInstance(
                KeyProperties.KEY_ALGORITHM_AES,
                ANDROID_KEYSTORE,
            )
            generator.init(
                KeyGenParameterSpec.Builder(
                    KEY_ALIAS,
                    KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
                )
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .setKeySize(256)
                    .setRandomizedEncryptionRequired(true)
                    .build(),
            )
            return generator.generateKey()
        } catch (error: Exception) {
            throw BridgeException(
                "keystore_unavailable",
                "Der Android Keystore konnte keinen Schlüssel erzeugen.",
            )
        }
    }

    private fun decodeBase64(envelope: JSONObject, field: String): ByteArray {
        val value = envelope.optString(field, "")
        if (value.isEmpty()) {
            throw BridgeException("key_unwrap_failed", "Die Schlüsseldatei ist unvollständig.")
        }
        return try {
            Base64.decode(value, Base64.NO_WRAP)
        } catch (error: Exception) {
            throw BridgeException("key_unwrap_failed", "Die Schlüsseldatei enthält ungültige Daten.")
        }
    }

    private fun storageInfo(): Map<String, Any?> {
        val journal = File(dataDirectory(), JOURNAL_FILE_NAME)
        return mapOf(
            "data_dir" to dataDirectory().absolutePath,
            "journal_file" to journal.absolutePath,
            "journal_bytes" to if (journal.exists()) journal.length() else 0L,
            "key_wrap_file" to keyWrapFile().absolutePath,
            "key_wrap_format" to KEY_WRAP_FORMAT,
            "keystore" to ANDROID_KEYSTORE,
            "keystore_alias" to KEY_ALIAS,
            "key_wrap_present" to keyWrapFile().exists(),
        )
    }

    // ------------------------------------------------------ Dokumentauswahl

    private fun readDocument(uri: Uri): Map<String, Any?> {
        val name = displayName(uri)
        val descriptor = contentResolver.openFileDescriptor(uri, "r")
        val declaredSize = descriptor?.statSize ?: -1L
        descriptor?.close()
        if (declaredSize > MAX_DOCUMENT_BYTES) {
            throw BridgeException(
                "document_too_large",
                "Das Dokument ist größer als $MAX_DOCUMENT_BYTES Byte.",
            )
        }
        val input = contentResolver.openInputStream(uri)
            ?: throw BridgeException("io_error", "Das Dokument konnte nicht geöffnet werden.")
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(BUFFER_SIZE)
        var total = 0L
        input.use { stream ->
            while (true) {
                val read = stream.read(buffer)
                if (read < 0) break
                total += read
                if (total > MAX_DOCUMENT_BYTES) {
                    throw BridgeException(
                        "document_too_large",
                        "Das Dokument ist größer als $MAX_DOCUMENT_BYTES Byte.",
                    )
                }
                output.write(buffer, 0, read)
            }
        }
        return mapOf(
            "name" to name,
            "size" to total,
            "bytes" to output.toByteArray(),
        )
    }

    private fun writeDocument(uri: Uri, bytes: ByteArray): Map<String, Any?> {
        val output = contentResolver.openOutputStream(uri, "wt")
            ?: throw BridgeException("io_error", "Das Dokument konnte nicht angelegt werden.")
        output.use { stream ->
            stream.write(bytes)
            stream.flush()
        }
        return mapOf(
            "name" to displayName(uri),
            "size" to bytes.size.toLong(),
            "uri" to uri.toString(),
        )
    }

    private fun displayName(uri: Uri): String {
        var name: String? = null
        try {
            contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (index >= 0 && !cursor.isNull(index)) {
                        name = cursor.getString(index)
                    }
                }
            }
        } catch (_: Exception) {
            // Der Dateiname ist nur für die Anzeige wichtig.
        }
        if (name.isNullOrEmpty()) {
            name = uri.lastPathSegment ?: "dokument"
        }
        return name!!
    }

    // ------------------------------------------------------------ Hilfen

    private fun runAsync(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                runOnUiThread { result.success(value) }
            } catch (error: BridgeException) {
                runOnUiThread { result.error(error.code, error.message, null) }
            } catch (error: Throwable) {
                runOnUiThread {
                    result.error(
                        "io_error",
                        error.message ?: error.javaClass.simpleName,
                        null,
                    )
                }
            }
        }
    }

    private fun utcNow(): String {
        val format = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
        format.timeZone = TimeZone.getTimeZone("UTC")
        return format.format(Date())
    }

    private class BridgeException(val code: String, override val message: String) : Exception(message)

    private companion object {
        const val CHANNEL = "de.themorpheus.morphhealth.local/platform"
        const val DATA_DIR_NAME = "morphhealth"
        const val JOURNAL_FILE_NAME = "morphhealth.journal"
        const val KEY_WRAP_FILE_NAME = "morphhealth-key.wrap"
        const val KEY_WRAP_FORMAT = "morphhealth.keywrap"
        const val KEY_WRAP_AAD = "morphhealth.dek.v1"
        const val KEY_ALIAS = "morphhealth.dek.v1"
        const val ANDROID_KEYSTORE = "AndroidKeyStore"
        const val TRANSFORMATION = "AES/GCM/NoPadding"
        const val GCM_TAG_BITS = 128
        const val DEK_LENGTH = 32
        const val MAX_DOCUMENT_BYTES = 96L * 1024L * 1024L
        const val BUFFER_SIZE = 64 * 1024
        const val REQUEST_READ = 0x4D48
        const val REQUEST_WRITE = 0x4D49
        const val KIND_READ = 1
        const val KIND_WRITE = 2
    }
}
