package ir.dentaldesk.backup.entity;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "TBL_BACKUP_RECORD")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BackupRecord {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 260)
    private String fileName;

    @Column(nullable = false, length = 2000)
    private String filePath;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private BackupType type;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private BackupStatus status;

    @Enumerated(EnumType.STRING)
    private BackupIntegrity integrity;

    @Enumerated(EnumType.STRING)
    private BackupFrequency scheduleKind;

    private Long sizeBytes;

    @Column(length = 64)
    private String sha256;

    @Column(length = 2000)
    private String errorMessage;

    private LocalDateTime createdAt;

    private LocalDateTime finishedAt;
}
