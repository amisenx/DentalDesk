package ir.dentaldesk.backup.util;

import javax.crypto.Cipher;
import javax.crypto.SecretKey;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.PBEKeySpec;
import javax.crypto.spec.SecretKeySpec;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;

/**
 * AES-256-GCM and PBKDF2 helpers. Callers wipe passwords; this class
 * never logs material.
 */
public final class BackupCrypto {

    public static final int KEY_BYTES = 32;
    public static final int IV_BYTES = 12;
    public static final int SALT_BYTES = 16;
    public static final int ITERATIONS = 210_000;
    public static final int GCM_TAG_BITS = 128;

    private static final SecureRandom RANDOM = new SecureRandom();

    private BackupCrypto() {
    }

    public static byte[] randomBytes(int length) {
        byte[] bytes = new byte[length];
        RANDOM.nextBytes(bytes);
        return bytes;
    }

    public static byte[] deriveKey(char[] password, byte[] salt, int iterations)
            throws GeneralSecurityException {
        PBEKeySpec spec = new PBEKeySpec(password, salt, iterations, KEY_BYTES * 8);
        try {
            SecretKeyFactory factory = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256");
            return factory.generateSecret(spec).getEncoded();
        } finally {
            spec.clearPassword();
        }
    }

    public static byte[] encrypt(byte[] key, byte[] iv, byte[] plaintext)
            throws GeneralSecurityException {
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.ENCRYPT_MODE, keySpec(key), new GCMParameterSpec(GCM_TAG_BITS, iv));
        return cipher.doFinal(plaintext);
    }

    public static byte[] decrypt(byte[] key, byte[] iv, byte[] ciphertext)
            throws GeneralSecurityException {
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.DECRYPT_MODE, keySpec(key), new GCMParameterSpec(GCM_TAG_BITS, iv));
        return cipher.doFinal(ciphertext);
    }

    public static byte[] wrapDek(byte[] dek, char[] password, byte[] salt, int iterations)
            throws GeneralSecurityException {
        byte[] kek = deriveKey(password, salt, iterations);
        try {
            byte[] iv = randomBytes(IV_BYTES);
            byte[] wrapped = encrypt(kek, iv, dek);
            byte[] out = new byte[iv.length + wrapped.length];
            System.arraycopy(iv, 0, out, 0, iv.length);
            System.arraycopy(wrapped, 0, out, iv.length, wrapped.length);
            return out;
        } finally {
            Arrays.fill(kek, (byte) 0);
        }
    }

    public static byte[] unwrapDek(byte[] wrapped, char[] password, byte[] salt, int iterations)
            throws GeneralSecurityException {
        if (wrapped.length <= IV_BYTES) {
            throw new GeneralSecurityException("Wrapped key is too short");
        }
        byte[] kek = deriveKey(password, salt, iterations);
        try {
            byte[] iv = Arrays.copyOfRange(wrapped, 0, IV_BYTES);
            byte[] ct = Arrays.copyOfRange(wrapped, IV_BYTES, wrapped.length);
            return decrypt(kek, iv, ct);
        } finally {
            Arrays.fill(kek, (byte) 0);
        }
    }

    private static SecretKey keySpec(byte[] key) {
        return new SecretKeySpec(key, "AES");
    }
}
