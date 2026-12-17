import de.themorpheus.morphhealth.local.VaultFormat;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.channels.*;
import java.nio.file.*;
import java.util.Arrays;
import javax.crypto.spec.SecretKeySpec;
import static java.nio.file.StandardOpenOption.*;

/** Private stdio worker used by mh.dart. The CLI's stdout is separate. */
public final class DesktopVault {
    public static void main(String[] args) {
        try {
            run(args);
        } catch (Exception e) {
            System.err.println("Unable to open vault. Check the key, directory, lock and file integrity.");
            System.exit(3);
        }
    }

    private static void run(String[] args) throws Exception {
        Path directory = Paths.get(args[0]).toRealPath();
        Path suppliedKey = Paths.get(args[1]).toAbsolutePath().normalize();
        Path keyPath = suppliedKey.toRealPath();
        if (suppliedKey.startsWith(directory) || keyPath.startsWith(directory) || Files.size(keyPath) != 32) throw new IOException();
        byte[] raw = Files.readAllBytes(keyPath);
        SecretKeySpec key = new SecretKeySpec(raw, "AES");
        Arrays.fill(raw, (byte) 0);
        try (FileChannel channel = FileChannel.open(directory.resolve("vault.lock"), CREATE, WRITE, LinkOption.NOFOLLOW_LINKS);
             FileLock lock = channel.tryLock();
             BufferedReader input = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8));
             PrintWriter output = new PrintWriter(new OutputStreamWriter(System.out, StandardCharsets.UTF_8), true)) {
            if (lock == null) throw new IOException();
            Path file = directory.resolve("vault.mhl");
            if (Files.isSymbolicLink(file)) throw new IOException();
            if (Files.exists(file)) {
                if (Files.size(file) > VaultFormat.FILE_LIMIT) throw new IOException();
                byte[] plain = VaultFormat.openLocal(Files.readAllBytes(file), key);
                output.println(new String(plain, StandardCharsets.UTF_8));
                Arrays.fill(plain, (byte) 0);
            } else {
                output.println("-");
            }
            String line;
            while ((line = input.readLine()) != null) {
                try {
                    byte[] bytes = line.getBytes(StandardCharsets.UTF_8);
                    byte[] cipher;
                    try {
                        cipher = VaultFormat.sealLocal(bytes, key);
                    } finally {
                        Arrays.fill(bytes, (byte) 0);
                    }
                    Path tmp = Files.createTempFile(directory, ".vault-", ".tmp");
                    boolean committed = false;
                    try {
                        try (FileOutputStream stream = new FileOutputStream(tmp.toFile())) {
                            stream.write(cipher);
                            stream.getFD().sync();
                        }
                        Files.move(tmp, file, StandardCopyOption.ATOMIC_MOVE, StandardCopyOption.REPLACE_EXISTING);
                        committed = true;
                        try (FileChannel dir = FileChannel.open(directory, READ)) {
                            dir.force(true);
                        } catch (IOException | UnsupportedOperationException ignored) {
                            // The atomic replacement is already visible. Some filesystems
                            // do not support an additional directory fsync.
                        }
                    } finally {
                        if (!committed) Files.deleteIfExists(tmp);
                    }
                    output.println("OK");
                } catch (Exception e) {
                    output.println("ERR");
                }
            }
        }
    }
}
