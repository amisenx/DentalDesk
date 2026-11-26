package ir.dentaldesk.backup.dto;

import lombok.Builder;
import lombok.Value;

import java.time.LocalDateTime;
import java.util.List;

@Value
@Builder
public class BackupInspectDto {
    String path;
    String fileName;
    LocalDateTime createdAt;
    String appVersion;
    int formatVersion;
    String databaseEngine;
    long sizeBytes;
    int attachmentCount;
    boolean encrypted;
    List<String> files;
}
