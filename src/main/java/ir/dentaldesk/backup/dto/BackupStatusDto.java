package ir.dentaldesk.backup.dto;

import lombok.Builder;
import lombok.Value;

import java.time.LocalDateTime;

@Value
@Builder
public class BackupStatusDto {
    LocalDateTime lastSuccessfulAt;
    String lastStatus;
    long availableCount;
    String destination;
    Long lastSizeBytes;
    boolean autoEnabled;
    boolean lastBackupStale;
    String staleWarning;
    boolean passphraseConfigured;
    LocalDateTime nextScheduledAt;
    BackupJobDto job;
}
