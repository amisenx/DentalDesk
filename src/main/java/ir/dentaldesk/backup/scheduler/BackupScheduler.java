package ir.dentaldesk.backup.scheduler;

import ir.dentaldesk.backup.service.BackupService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
@Slf4j
public class BackupScheduler {

    private final BackupService backupService;

    @Scheduled(fixedDelay = 60_000, initialDelay = 90_000)
    public void tick() {
        try {
            backupService.runDueAutomaticBackup();
        } catch (RuntimeException ex) {
            log.warn("Automatic backup tick failed: {}", ex.getMessage());
        }
    }
}
