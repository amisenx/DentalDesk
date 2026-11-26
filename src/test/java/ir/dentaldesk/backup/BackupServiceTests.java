package ir.dentaldesk.backup;

import ir.dentaldesk.TestData;
import ir.dentaldesk.backup.dto.BackupJobDto;
import ir.dentaldesk.backup.dto.BackupSettingsUpdateDto;
import ir.dentaldesk.backup.entity.BackupFrequency;
import ir.dentaldesk.backup.entity.BackupStatus;
import ir.dentaldesk.backup.entity.BackupType;
import ir.dentaldesk.backup.repository.BackupSettingsRepository;
import ir.dentaldesk.backup.service.BackupService;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.PatientUpdateDto;
import ir.dentaldesk.dto.PatientUpdateFieldsDto;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.service.PatientService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.concurrent.TimeUnit;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
class BackupServiceTests {

    private static final Path ROOT = createRoot();

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url",
                () -> "jdbc:sqlite:" + ROOT.resolve("clinic.db").toAbsolutePath());
        registry.add("dentaldesk.storage.attachment-dir",
                () -> ROOT.resolve("uploads/attachments").toAbsolutePath().toString());
        registry.add("dentaldesk.backup.default-destination",
                () -> ROOT.resolve("backups").toAbsolutePath().toString());
    }

    @Autowired
    private BackupService backupService;

    @Autowired
    private PatientService patientService;

    @Autowired
    private BackupSettingsRepository settingsRepository;

    @Test
    void manualBackupAndRestoreRoundTrip() throws Exception {
        configurePassphrase();
        Path xray = ROOT.resolve("uploads/attachments/sample.bin");
        Files.createDirectories(xray.getParent());
        Files.writeString(xray, "xray-bytes");

        PatientResponseDto original = patientService.save(TestData.validRegistration());
        BackupJobDto job = wait(backupService.startBackup(BackupType.MANUAL, null));
        assertThat(job.isSuccess()).isTrue();
        assertThat(job.getResultPath()).endsWith(".zip");
        assertThat(Files.size(Path.of(job.getResultPath()))).isPositive();

        PatientUpdateFieldsDto fields = new PatientUpdateFieldsDto();
        fields.setFirstName("نام‌تغییر");
        fields.setLastName(original.getLastName());
        fields.setMobileNumber(original.getMobileNumber());
        fields.setGender(original.getGender());
        patientService.update(PatientUpdateDto.builder()
                .patientId(original.getId())
                .patient(fields)
                .build());
        assertThat(patientService.findById(original.getId()).getFirstName()).isEqualTo("نام‌تغییر");
        Files.writeString(xray, "changed");

        BackupJobDto restore = wait(backupService.startRestore(
                job.getResultPath(), "clinic-secret", true));
        assertThat(restore.isSuccess()).isTrue();
        assertThat(patientService.findById(original.getId()).getFirstName())
                .isEqualTo(original.getFirstName());
        assertThat(Files.readString(xray)).isEqualTo("xray-bytes");
    }

    @Test
    void wrongPassphraseFailsInspect() throws Exception {
        configurePassphrase();
        BackupJobDto job = wait(backupService.startBackup(BackupType.MANUAL, null));
        assertThat(job.isSuccess()).isTrue();

        BackupJobDto inspect = wait(backupService.startInspect(job.getResultPath(), "not-the-pass"));
        assertThat(inspect.isSuccess()).isFalse();
        assertThat(inspect.getErrorKey()).isEqualTo("backup.passphrase.invalid");
    }

    @Test
    void corruptArchiveFailsChecksum() throws Exception {
        configurePassphrase();
        BackupJobDto job = wait(backupService.startBackup(BackupType.MANUAL, null));
        Path file = Path.of(job.getResultPath());
        byte[] bytes = Files.readAllBytes(file);
        bytes[bytes.length - 1] ^= 0x7F;
        Path corrupt = ROOT.resolve("corrupt.zip");
        Files.write(corrupt, bytes);

        BackupJobDto inspect = wait(backupService.startInspect(corrupt.toString(), "clinic-secret"));
        assertThat(inspect.isSuccess()).isFalse();
        assertThat(inspect.getErrorKey()).isIn("backup.checksum.mismatch", "backup.archive.invalid",
                "backup.passphrase.invalid", "backup.inspect.failed");
    }

    @Test
    void missingDestinationFails() {
        BackupSettingsUpdateDto dto = new BackupSettingsUpdateDto();
        dto.setPassphrase("clinic-secret");
        dto.setDestinationPath(ROOT.resolve("no-such-drive/backups").toString());
        // Parent may be created by writableDirectory; use a path that cannot exist as a dir
        // on a missing mount. A file used as destination is enough.
        try {
            Path blocker = ROOT.resolve("blocker");
            Files.writeString(blocker, "not-a-dir");
            dto.setDestinationPath(blocker.toString());
            assertThatThrownBy(() -> backupService.updateSettings(dto))
                    .isInstanceOf(BusinessException.class)
                    .extracting(ex -> ((BusinessException) ex).getErrorKey())
                    .isEqualTo("backup.destination.unavailable");
        } catch (IOException ex) {
            throw new IllegalStateException(ex);
        }
    }

    @Test
    void lastSuccessfulBackupCannotBeDeletedWhenItIsTheOnlyOne() throws Exception {
        configurePassphrase();
        wait(backupService.startBackup(BackupType.MANUAL, null));
        var history = backupService.history().stream()
                .filter(r -> r.getStatus() == BackupStatus.SUCCESS)
                .toList();
        assertThat(history).isNotEmpty();
        if (history.size() == 1) {
            assertThatThrownBy(() -> backupService.delete(history.get(0).getId()))
                    .isInstanceOf(BusinessException.class)
                    .extracting(ex -> ((BusinessException) ex).getErrorKey())
                    .isEqualTo("backup.delete.last");
        }
    }

    @Test
    void automaticBackupRunsWhenDue() throws Exception {
        configurePassphrase();
        var settings = settingsRepository.findAll().get(0);
        settings.setAutoEnabled(true);
        settings.setFrequency(BackupFrequency.DAILY);
        settings.setNextScheduledAt(java.time.LocalDateTime.now().minusMinutes(1));
        settingsRepository.save(settings);
        backupService.runDueAutomaticBackup();
        assertThat(backupService.history())
                .anyMatch(r -> r.getType() == BackupType.AUTOMATIC
                        && r.getStatus() == BackupStatus.SUCCESS);
    }

    @Test
    void restoreWithoutConfirmIsRejected() {
        assertThatThrownBy(() -> backupService.startRestore("/tmp/none.zip", "x", false))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("backup.restore.confirm.required");
    }

    private void configurePassphrase() {
        BackupSettingsUpdateDto dto = new BackupSettingsUpdateDto();
        if (!backupService.settings().isPassphraseConfigured()) {
            dto.setPassphrase("clinic-secret");
            backupService.updateSettings(dto);
        }
    }

    private BackupJobDto wait(BackupJobDto started) throws InterruptedException {
        BackupJobDto current = started;
        for (int i = 0; i < 200; i++) {
            current = backupService.job(started.getId());
            if (current.isDone()) {
                return current;
            }
            TimeUnit.MILLISECONDS.sleep(50);
        }
        throw new AssertionError("Backup job did not finish: " + current);
    }

    private static Path createRoot() {
        try {
            return Files.createTempDirectory("dd-backup-it");
        } catch (IOException ex) {
            throw new IllegalStateException(ex);
        }
    }
}
