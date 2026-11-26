package ir.dentaldesk.backup.repository;

import ir.dentaldesk.backup.entity.BackupRecord;
import ir.dentaldesk.backup.entity.BackupStatus;
import ir.dentaldesk.backup.entity.BackupType;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface BackupRecordRepository extends JpaRepository<BackupRecord, Long> {

    List<BackupRecord> findAllByOrderByCreatedAtDesc();

    Optional<BackupRecord> findFirstByStatusOrderByFinishedAtDesc(BackupStatus status);

    long countByStatus(BackupStatus status);

    List<BackupRecord> findByTypeAndStatusOrderByCreatedAtAsc(BackupType type, BackupStatus status);
}
