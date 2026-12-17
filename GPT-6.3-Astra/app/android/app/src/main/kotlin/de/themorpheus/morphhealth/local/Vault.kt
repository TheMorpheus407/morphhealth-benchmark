package de.themorpheus.morphhealth.local

import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

internal object Vault {
    private val random = SecureRandom()
    private val local = "MHL1".toByteArray()
    private val backup = "MHB1".toByteArray()

    private fun seal(key: SecretKey, data: ByteArray, header: ByteArray): ByteArray {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key)
        check(c.iv.size == 12)
        c.updateAAD(header)
        return c.iv + c.doFinal(data)
    }

    private fun open(key: SecretKey, data: ByteArray, header: ByteArray): ByteArray {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        val start = header.size
        require(data.size >= start + 28 && header.contentEquals(data.copyOfRange(0, start)))
        c.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, data, start, 12))
        c.updateAAD(header)
        return c.doFinal(data, start + 12, data.size - start - 12)
    }

    // Only the fresh data key travels through the Android Keystore provider.
    fun store(master: SecretKey, data: ByteArray): ByteArray {
        val key = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
        val header = local + seal(master, key.encoded, local)
        return header + seal(key, data, header)
    }

    fun load(master: SecretKey, data: ByteArray): ByteArray {
        val header = data.copyOfRange(0, 64)
        val key = SecretKeySpec(open(master, header, local), "AES")
        return open(key, data, header)
    }

    private fun derive(pass: String, salt: ByteArray): SecretKey {
        val spec = PBEKeySpec(pass.toCharArray(), salt, 600000, 256)
        try {
            return SecretKeySpec(SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                .generateSecret(spec).encoded, "AES")
        } finally {
            spec.clearPassword()
        }
    }

    fun protect(pass: String, plain: ByteArray): ByteArray {
        require(pass.length in 10..1024)
        val salt = ByteArray(16).also { random.nextBytes(it) }
        val header = backup + salt
        return header + seal(derive(pass, salt), plain, header)
    }

    fun restore(pass: String, data: ByteArray): ByteArray {
        require(data.size >= 48)
        val salt = data.copyOfRange(4, 20)
        return open(derive(pass, salt), data, backup + salt)
    }
}
