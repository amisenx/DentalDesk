package ir.dentaldesk.backup.dto;

import ir.dentaldesk.backup.entity.BackupFrequency;
import lombok.Builder;
import lombok.Value;

import java.time.LocalDateTime;

@Value
@Builder
public class BackupSettingsDto {
    boolean autoEnabled;
    BackupFrequency frequency;
    String destinationPath;
    String fallbackPath;
    int retainDaily;
    int retainWeekly;
    int retainMonthly;
    boolean passphraseConfigured;
    LocalDateTime nextScheduledAt;
}
