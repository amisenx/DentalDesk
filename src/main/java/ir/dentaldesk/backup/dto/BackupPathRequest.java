package ir.dentaldesk.backup.dto;

import lombok.Data;

@Data
public class BackupPathRequest {
    private String path;
    private String passphrase;
    private Boolean confirm;
}
