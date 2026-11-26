package ir.dentaldesk.backup;

import ir.dentaldesk.backup.util.BackupCrypto;
import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class BackupCryptoTest {

    @Test
    void encryptDecryptRoundTrip() throws Exception {
        byte[] key = BackupCrypto.randomBytes(BackupCrypto.KEY_BYTES);
        byte[] iv = BackupCrypto.randomBytes(BackupCrypto.IV_BYTES);
        byte[] plain = "clinic-data".getBytes(StandardCharsets.UTF_8);

        byte[] cipher = BackupCrypto.encrypt(key, iv, plain);
        assertThat(cipher).isNotEqualTo(plain);
        assertThat(BackupCrypto.decrypt(key, iv, cipher)).isEqualTo(plain);
    }

    @Test
    void wrapAndUnwrapDek() throws Exception {
        byte[] dek = BackupCrypto.randomBytes(BackupCrypto.KEY_BYTES);
        byte[] salt = BackupCrypto.randomBytes(BackupCrypto.SALT_BYTES);
        char[] password = "restore-pass".toCharArray();

        byte[] wrapped = BackupCrypto.wrapDek(dek, password, salt, BackupCrypto.ITERATIONS);
        byte[] opened = BackupCrypto.unwrapDek(wrapped, password, salt, BackupCrypto.ITERATIONS);
        assertThat(opened).isEqualTo(dek);

        assertThatThrownBy(() -> BackupCrypto.unwrapDek(
                wrapped, "wrong-pass".toCharArray(), salt, BackupCrypto.ITERATIONS))
                .isInstanceOf(Exception.class);
        Arrays.fill(password, '\0');
    }
}
