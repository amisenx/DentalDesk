package ir.dentaldesk.backup.service;

import ir.dentaldesk.backup.util.BackupCrypto;
import ir.dentaldesk.backup.util.BackupPaths;
import ir.dentaldesk.exception.BusinessException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.util.Arrays;
import java.util.Base64;
import java.util.EnumSet;
import java.util.Set;

/**
 * Holds the AES-256 data key on this computer and wraps it with the
 * clinic passphrase. The passphrase itself is never written to disk.
 */
@Service
@RequiredArgsConstructor
public class BackupEncryptionService {

    private final BackupPaths paths;

    public byte[] loadOrCreateMachineDek() {
        Path file = paths.machineKeyFile();
        try {
            if (Files.exists(file)) {
                byte[] key = Files.readAllBytes(file);
                if (key.length != BackupCrypto.KEY_BYTES) {
                    throw new BusinessException("backup.key.invalid");
                }
                return key;
            }
            Files.createDirectories(file.getParent());
            byte[] key = BackupCrypto.randomBytes(BackupCrypto.KEY_BYTES);
            Files.write(file, key);
            restrict(file);
            return key;
        } catch (IOException ex) {
            throw new BusinessException("backup.key.io");
        }
    }

    public void storeMachineDek(byte[] dek) {
        Path file = paths.machineKeyFile();
        try {
            Files.createDirectories(file.getParent());
            Files.write(file, dek);
            restrict(file);
        } catch (IOException ex) {
            throw new BusinessException("backup.key.io");
        }
    }

    public WrapResult wrap(byte[] dek, char[] passphrase) {
        try {
            byte[] salt = BackupCrypto.randomBytes(BackupCrypto.SALT_BYTES);
            byte[] wrapped = BackupCrypto.wrapDek(
                    dek, passphrase, salt, BackupCrypto.ITERATIONS);
            return new WrapResult(
                    Base64.getEncoder().encodeToString(salt),
                    BackupCrypto.ITERATIONS,
                    Base64.getEncoder().encodeToString(wrapped)
            );
        } catch (Exception ex) {
            throw new BusinessException("backup.passphrase.wrap");
        }
    }

    public byte[] unwrap(String saltB64, int iterations, String wrappedB64, char[] passphrase) {
        try {
            byte[] salt = Base64.getDecoder().decode(saltB64);
            byte[] wrapped = Base64.getDecoder().decode(wrappedB64);
            return BackupCrypto.unwrapDek(wrapped, passphrase, salt, iterations);
        } catch (Exception ex) {
            throw new BusinessException("backup.passphrase.invalid");
        }
    }

    public byte[] encrypt(byte[] dek, byte[] iv, byte[] plaintext) {
        try {
            return BackupCrypto.encrypt(dek, iv, plaintext);
        } catch (Exception ex) {
            throw new BusinessException("backup.encrypt.failed");
        }
    }

    public byte[] decrypt(byte[] dek, byte[] iv, byte[] ciphertext) {
        try {
            return BackupCrypto.decrypt(dek, iv, ciphertext);
        } catch (Exception ex) {
            throw new BusinessException("backup.decrypt.failed");
        }
    }

    public void wipe(byte[] material) {
        if (material != null) {
            Arrays.fill(material, (byte) 0);
        }
    }

    private static void restrict(Path file) {
        try {
            Set<PosixFilePermission> perms = EnumSet.of(
                    PosixFilePermission.OWNER_READ,
                    PosixFilePermission.OWNER_WRITE
            );
            Files.setPosixFilePermissions(file, perms);
        } catch (UnsupportedOperationException | IOException ignored) {
            // Windows has no POSIX bits; NTFS ACLs stay as the creating user.
        }
    }

    public record WrapResult(String salt, int iterations, String wrappedDek) {
    }
}
