package ir.dentaldesk.backup.dto;

import lombok.Builder;
import lombok.Value;

@Value
@Builder
public class BackupJobDto {
    String id;
    String operation;
    int percent;
    String phase;
    boolean done;
    boolean success;
    String errorKey;
    String errorMessage;
    String resultPath;
    Long resultBytes;
    BackupInspectDto inspect;
}
