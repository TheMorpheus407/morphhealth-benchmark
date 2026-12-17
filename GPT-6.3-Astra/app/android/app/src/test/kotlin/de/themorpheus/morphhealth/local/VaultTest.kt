package de.themorpheus.morphhealth.local

import java.security.GeneralSecurityException
import javax.crypto.KeyGenerator
import org.junit.Assert.*
import org.junit.Test

class VaultTest {
    private val sample = """{"name":"Kopfschmerzen 🌙","note":"persönlich"}""".toByteArray()
    private fun master() = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()

    @Test fun localRoundTrip() {
        val key = master()
        val sealed = Vault.store(key, sample)
        assertFalse(sealed.contentEquals(Vault.store(key, sample)))
        assertArrayEquals(sample, Vault.load(key, sealed))
        assertThrows(GeneralSecurityException::class.java) { Vault.load(master(), sealed) }
        sealed[32] = (sealed[32].toInt() xor 1).toByte()
        assertThrows(GeneralSecurityException::class.java) { Vault.load(key, sealed) }
    }

    @Test fun portableRoundTrip() {
        val pass = "sehr langes Passwort ö😊"
        val bytes = Vault.protect(pass, sample)
        assertEquals(sample.size+48, bytes.size)
        assertFalse(bytes.contentEquals(Vault.protect(pass, sample)))
        assertArrayEquals(sample, Vault.restore(pass, bytes))
        assertThrows(GeneralSecurityException::class.java) { Vault.restore(pass+"?", bytes) }
        bytes[48] = (bytes[48].toInt() xor 1).toByte()
        assertThrows(GeneralSecurityException::class.java) { Vault.restore(pass, bytes) }
        assertThrows(IllegalArgumentException::class.java) { Vault.restore(pass, ByteArray(12)) }
    }
}
