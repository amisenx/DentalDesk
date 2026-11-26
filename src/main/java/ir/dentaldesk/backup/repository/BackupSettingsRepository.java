package ir.dentaldesk.backup.repository;

import ir.dentaldesk.backup.entity.BackupSettings;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BackupSettingsRepository extends JpaRepository<BackupSettings, Long> {
}
