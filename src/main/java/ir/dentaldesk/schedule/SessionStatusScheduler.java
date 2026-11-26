package ir.dentaldesk.schedule;

import ir.dentaldesk.service.TreatmentSessionService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Keeps the session workflow honest over time: reservations made
 * before their appointment and still {@code SCHEDULED} 30 minutes
 * past that hour, that nobody closed (completed, cancelled, started
 * or rebooked), automatically become NO_SHOW. A session entered
 * after its appointment is a backfilled record and is left as saved.
 *
 * <p>Only {@code SCHEDULED} sessions are ever swept — any manually
 * set state (in progress, completed, cancelled) is respected. The
 * sweep runs at startup and then every minute, so a 10:00
 * reservation is flipped shortly after 10:30; the one-minute
 * cadence also covers sessions that passed while the app was
 * closed.</p>
 */
@Component
@RequiredArgsConstructor
@Slf4j
public class SessionStatusScheduler {

    private final TreatmentSessionService treatmentSessionService;

    @EventListener(ApplicationReadyEvent.class)
    public void sweepAtStartup() {
        sweep();
    }

    @Scheduled(fixedDelay = 60_000, initialDelay = 60_000)
    public void sweepPeriodically() {
        sweep();
    }

    private void sweep() {
        try {
            int swept = treatmentSessionService.markOverdueReservationsAsNoShow();
            if (swept > 0) {
                log.info("Overdue reservation sweep: {} SCHEDULED sessions past "
                                + "the 30-minute grace window marked NO_SHOW",
                        swept);
            }
        } catch (RuntimeException ex) {
            // A sweep failure must never take the app down.
            log.warn("Overdue reservation sweep failed: {}", ex.getMessage());
        }
    }
}
