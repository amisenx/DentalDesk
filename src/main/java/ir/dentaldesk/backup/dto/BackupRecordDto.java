package ir.dentaldesk.backup.dto;

import ir.dentaldesk.backup.entity.BackupFrequency;
import ir.dentaldesk.backup.entity.BackupIntegrity;
import ir.dentaldesk.backup.entity.BackupStatus;
import ir.dentaldesk.backup.entity.BackupType;
import lombok.Builder;
import lombok.Value;

import java.time.LocalDateTime;

@Value
@Builder
public class BackupRecordDto {
    Long id;
    String fileName;
    String filePath;
    BackupType type;
    BackupStatus status;
    BackupIntegrity integrity;
    BackupFrequency scheduleKind;
    Long sizeBytes;
    String sha256;
    String errorMessage;
    LocalDateTime createdAt;
    LocalDateTime finishedAt;
}
