package de.themorpheus.morphhealth.local;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;
import javax.crypto.Cipher;
import javax.crypto.SecretKey;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.PBEKeySpec;
import javax.crypto.spec.SecretKeySpec;

/** Binary, versioned envelope shared with the Linux maintenance process. */
public final class VaultFormat {
    public static final int FILE_LIMIT = 128 * 1024 * 1024;
    private static final byte[] LOCAL = "MHL1".getBytes(StandardCharsets.US_ASCII);
    private static final byte[] BACKUP = "MHB1".getBytes(StandardCharsets.US_ASCII);
    private static final int NONCE = 12;
    private static final int SALT = 16;
    private static final int ITERATIONS = 600000;

    private VaultFormat() {}

    public static byte[] sealLocal(byte[] data, SecretKey key)
            throws GeneralSecurityException, IOException {
        return seal(data, key, LOCAL);
    }

    public static byte[] openLocal(byte[] data, SecretKey key)
            throws GeneralSecurityException, IOException {
        check(data, LOCAL, LOCAL.length);
        return open(data, key, LOCAL.length);
    }

    public static byte[] sealBackup(byte[] data, char[] phrase)
            throws GeneralSecurityException, IOException {
        byte[] salt = new byte[SALT];
        new SecureRandom().nextBytes(salt);
        byte[] header = Arrays.copyOf(BACKUP, BACKUP.length + SALT);
        System.arraycopy(salt, 0, header, BACKUP.length, SALT);
        return seal(data, derive(phrase, salt), header);
    }

    public static byte[] openBackup(byte[] data, char[] phrase)
            throws GeneralSecurityException, IOException {
        check(data, BACKUP, BACKUP.length + SALT);
        byte[] salt = Arrays.copyOfRange(data, BACKUP.length, BACKUP.length + SALT);
        return open(data, derive(phrase, salt), BACKUP.length + SALT);
    }

    private static SecretKey derive(char[] phrase, byte[] salt)
            throws GeneralSecurityException {
        PBEKeySpec spec = new PBEKeySpec(phrase, salt, ITERATIONS, 256);
        byte[] raw = null;
        try {
            raw = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
            return new SecretKeySpec(raw, "AES");
        } finally {
            spec.clearPassword();
            if (raw != null) Arrays.fill(raw, (byte) 0);
        }
    }

    private static void check(byte[] data, byte[] magic, int prefix) throws IOException {
        if (data.length < prefix + NONCE + 16 || data.length > FILE_LIMIT) {
            throw new IOException("Invalid envelope length");
        }
        for (int i = 0; i < magic.length; i++) {
            if (data[i] != magic[i]) throw new IOException("Unknown envelope");
        }
    }

    private static byte[] seal(byte[] data, SecretKey key, byte[] header)
            throws GeneralSecurityException, IOException {
        if (data.length > FILE_LIMIT - header.length - NONCE - 16) {
            throw new IOException("Document too large");
        }
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        // Android Keystore requires provider-generated random IVs for encryption.
        cipher.init(Cipher.ENCRYPT_MODE, key);
        byte[] nonce = cipher.getIV();
        if (nonce.length != NONCE) throw new GeneralSecurityException("Unsupported nonce length");
        byte[] prefix = Arrays.copyOf(header, header.length + NONCE);
        System.arraycopy(nonce, 0, prefix, header.length, NONCE);
        cipher.updateAAD(prefix);
        byte[] output = Arrays.copyOf(prefix, prefix.length + cipher.getOutputSize(data.length));
        int bytes = cipher.doFinal(data, 0, data.length, output, prefix.length);
        if (prefix.length + bytes != output.length) throw new GeneralSecurityException("Invalid cipher output");
        return output;
    }

    private static byte[] open(byte[] data, SecretKey key, int prefix)
            throws GeneralSecurityException {
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(128, data, prefix, NONCE));
        int header = prefix + NONCE;
        cipher.updateAAD(data, 0, header);
        return cipher.doFinal(data, header, data.length - header);
    }
}
