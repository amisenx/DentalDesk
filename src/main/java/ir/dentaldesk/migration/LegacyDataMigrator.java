package ir.dentaldesk.migration;

import ir.dentaldesk.model.TreatmentSession;
import ir.dentaldesk.model.TreatmentSessionTooth;
import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import ir.dentaldesk.repository.TreatmentSessionRepository;
import ir.dentaldesk.repository.TreatmentSessionToothRepository;
import ir.dentaldesk.util.ToothLabelParser;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

/**
 * One-time, idempotent migration of legacy clinical data into the
 * normalized tooth model. The project has no Flyway/Liquibase — its
 * schema mechanism is Hibernate {@code ddl-auto=update} — so data
 * migrations run at startup, guarded per session: only sessions with
 * a non-blank legacy {@code treatedTeeth} value and no normalized
 * tooth rows yet are processed.
 * <p>
 * Values that cannot be parsed unambiguously are never discarded:
 * they stay in the legacy column and their session ids are reported
 * in the log for manual review.
 * <p>
 * The session <b>status</b> backfill belongs here too: sessions
 * recorded before the reservation/visit split carry real treatment
 * data (cost, description, treated teeth), so they are marked
 * COMPLETED instead of staying fresh reservations (SCHEDULED).
 */
@Component
@RequiredArgsConstructor
@Slf4j
public class LegacyDataMigrator implements ApplicationRunner {

    private final TreatmentSessionRepository sessionRepository;
    private final TreatmentSessionToothRepository toothRepository;

    @Override
    public void run(ApplicationArguments args) {
        migrateTreatedTeeth();
        migrateSessionStatuses();
        migrateSessionDeletedFlags();
    }

    /**
     * Backfills the soft-delete flag of sessions recorded before the
     * column existed: every legacy row is active (FALSE). Idempotent —
     * rows that already carry a value are never touched.
     */
    @Transactional
    public void migrateSessionDeletedFlags() {

        int backfilled = 0;

        for (TreatmentSession session : sessionRepository.findAll()) {

            if (session.getIsDeleted() != null) {
                continue;
            }

            session.setIsDeleted(false);
            sessionRepository.save(session);
            backfilled++;
        }

        if (backfilled > 0) {
            log.info("Session soft-delete backfill done: {} legacy sessions marked active", backfilled);
        }
    }

    /**
     * Visible for the migration integration test.
     */
    @Transactional
    public void migrateTreatedTeeth() {

        List<TreatmentSession> sessions = sessionRepository.findAll();

        int migratedSessions = 0;
        int createdTeeth = 0;
        List<Long> needsReview = new ArrayList<>();

        for (TreatmentSession session : sessions) {

            String legacy = session.getTreatedTeeth();
            if (legacy == null || legacy.isBlank()) {
                continue;
            }

            // Sessions that already have normalized teeth (created via
            // the new UI) keep their clinical data untouched.
            if (toothRepository.countByTreatmentSessionId(session.getId()) > 0) {
                continue;
            }

            List<ToothLabelParser.ParsedTooth> parsed = ToothLabelParser.parse(legacy);

            if (parsed == null) {
                needsReview.add(session.getId());
                continue;
            }

            for (ToothLabelParser.ParsedTooth tooth : parsed) {

                if (toothRepository.existsByTreatmentSessionIdAndQuadrantAndToothNumber(
                        session.getId(), tooth.quadrant(), tooth.toothNumber())) {
                    continue;
                }

                TreatmentSessionTooth entry = new TreatmentSessionTooth();
                entry.setTreatmentSession(session);
                entry.setQuadrant(tooth.quadrant());
                entry.setToothNumber(tooth.toothNumber());
                entry.setToothNotes("انتقال‌یافته از متن قدیمی: " + legacy);
                toothRepository.save(entry);
                createdTeeth++;
            }

            // The legacy text stays in its column as the provenance
            // archive of the old session record.
            migratedSessions++;
        }

        if (needsReview.isEmpty()) {
            log.info("Legacy treated-teeth migration done: {} sessions normalized, {} tooth entries created",
                    migratedSessions, createdTeeth);
        } else {
            log.warn("Legacy treated-teeth migration done: {} sessions normalized, {} tooth entries created; "
                            + "{} sessions need manual review (unparseable legacy values, left as-is): {}",
                    migratedSessions, createdTeeth, needsReview.size(), needsReview);
        }
    }

    /**
     * Backfills the workflow status of sessions recorded before the
     * reservation/visit split: anything with real treatment data is
     * COMPLETED, everything else stays a SCHEDULED reservation.
     * Idempotent — sessions with a status are never touched.
     */
    @Transactional
    public void migrateSessionStatuses() {

        int completed = 0;

        for (TreatmentSession session : sessionRepository.findAll()) {

            if (session.getStatus() != null) {
                continue;
            }

            boolean hasTreatmentData =
                    (session.getSessionCost() != null
                            && session.getSessionCost().signum() > 0)
                    || hasText(session.getTreatmentDescription())
                    || hasText(session.getChiefComplaint())
                    || hasText(session.getDoctorNotes());

            session.setStatus(hasTreatmentData
                    ? TreatmentSessionStatus.COMPLETED
                    : TreatmentSessionStatus.SCHEDULED);

            sessionRepository.save(session);

            if (hasTreatmentData) {
                completed++;
            }
        }

        if (completed > 0) {
            log.info("Legacy session-status backfill done: {} sessions marked COMPLETED, the rest SCHEDULED",
                    completed);
        }
    }

    private static boolean hasText(String value) {
        return value != null && !value.isBlank();
    }
}
