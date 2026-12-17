import de.themorpheus.morphhealth.local.VaultFormat;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;
import javax.crypto.spec.SecretKeySpec;

public final class VaultFormatTest {
    interface Attempt { void run() throws Exception; }

    private static void mustFail(Attempt action) throws Exception {
        try { action.run(); }
        catch (GeneralSecurityException | java.io.IOException expected) { return; }
        throw new AssertionError("Invalid envelope or credentials accepted");
    }

    public static void main(String[] args) throws Exception {
        byte[] plain = "{\"note\":\"Müdigkeit\"}".getBytes(StandardCharsets.UTF_8);
        byte[] rawKey = new byte[32];
        new SecureRandom().nextBytes(rawKey);
        var key = new SecretKeySpec(rawKey, "AES");
        var file = VaultFormat.sealLocal(plain, key);
        if (!Arrays.equals(plain, VaultFormat.openLocal(file, key))) throw new AssertionError();
        if (Arrays.equals(file, VaultFormat.sealLocal(plain, key))) throw new AssertionError("IV reuse");
        file[5] ^= 1;
        mustFail(() -> VaultFormat.openLocal(file, key));

        char[] phrase = "Lange ungewöhnliche Wörter 🐝".toCharArray();
        var backup = VaultFormat.sealBackup(plain, phrase);
        if (!Arrays.equals(plain, VaultFormat.openBackup(backup, phrase))) throw new AssertionError();
        if (Arrays.equals(backup, VaultFormat.sealBackup(plain, phrase))) throw new AssertionError("Salt reuse");
        mustFail(() -> VaultFormat.openBackup(backup, "wrong passphrase".toCharArray()));
        for (int offset : new int[]{0, 6, 25, 41, backup.length-1}) {
            byte[] altered = backup.clone();
            altered[offset] ^= 1;
            mustFail(() -> VaultFormat.openBackup(altered, phrase));
        }
        mustFail(() -> VaultFormat.openBackup(Arrays.copyOf(backup, 4), phrase));
        System.out.println("JCA envelope tests passed");
    }
}
