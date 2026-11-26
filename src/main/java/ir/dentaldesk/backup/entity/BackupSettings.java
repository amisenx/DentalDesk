package ir.dentaldesk.backup.entity;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "TBL_BACKUP_SETTINGS")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BackupSettings {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Builder.Default
    private boolean autoEnabled = true;

    @Enumerated(EnumType.STRING)
    @Builder.Default
    private BackupFrequency frequency = BackupFrequency.DAILY;

    @Column(length = 2000)
    private String destinationPath;

    @Column(length = 2000)
    private String fallbackPath;

    @Builder.Default
    private int retainDaily = 7;

    @Builder.Default
    private int retainWeekly = 4;

    @Builder.Default
    private int retainMonthly = 12;

    /** PBKDF2 salt. Never a password. */
    @Column(length = 128)
    private String passphraseSalt;

    @Builder.Default
    private int passphraseIterations = 210_000;

    /** AES-wrapped data key. Never a password. */
    @Column(length = 512)
    private String wrappedDek;

    private LocalDateTime nextScheduledAt;

    private LocalDateTime updatedAt;
}
