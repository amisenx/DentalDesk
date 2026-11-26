package ir.dentaldesk.backup.dto;

import ir.dentaldesk.backup.entity.BackupFrequency;
import lombok.Data;

@Data
public class BackupSettingsUpdateDto {
    private Boolean autoEnabled;
    private BackupFrequency frequency;
    private String destinationPath;
    private String fallbackPath;
    private Integer retainDaily;
    private Integer retainWeekly;
    private Integer retainMonthly;
    private String passphrase;
    private String currentPassphrase;
}
