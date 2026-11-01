package ir.dentaldesk.migration;

import ir.dentaldesk.AbstractIntegrationTest;
import ir.dentaldesk.TestData;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionToothRequestDto;
import ir.dentaldesk.model.TreatmentSession;
import ir.dentaldesk.model.enumeration.ToothQuadrant;
import ir.dentaldesk.repository.TreatmentSessionRepository;
import ir.dentaldesk.service.PatientService;
import ir.dentaldesk.service.TreatmentSessionService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class LegacyDataMigratorTests extends AbstractIntegrationTest {

    @Autowired
    private LegacyDataMigrator migrator;

    @Autowired
    private TreatmentSessionRepository sessionRepository;

    @Autowired
    private TreatmentSessionService treatmentSessionService;

    @Autowired
    private PatientService patientService;

    private TreatmentSessionResponseDto newSession(Long patientId) {
        return treatmentSessionService.createSession(
                TestData.validSession(patientId).build());
    }

    private void setLegacyTeeth(Long sessionId, String legacyText) {

        TreatmentSession session = sessionRepository.findById(sessionId).orElseThrow();
        session.setTreatedTeeth(legacyText);
        sessionRepository.save(session);
        sessionRepository.flush();
    }

    @Test
    void migratesParseableLegacyTreatedTeethIntoToothRows() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());
        TreatmentSessionResponseDto session = newSession(patient.getId());
        setLegacyTeeth(session.getId(), "۱۶، ۲۶، ۳۶");

        migrator.migrateTreatedTeeth();

        // Read the normalized teeth through the service API.
        var persisted = treatmentSessionService.findTeeth(session.getId());

        assertThat(persisted).hasSize(3);
        assertThat(persisted)
                .extracting(tooth -> tooth.getQuadrant())
                .containsExactlyInAnyOrder(
                        ToothQuadrant.UPPER_RIGHT,
                        ToothQuadrant.UPPER_LEFT,
                        ToothQuadrant.LOWER_LEFT);
        assertThat(persisted)
                .allMatch(tooth -> tooth.getToothNumber() == 6);
        // The legacy text is preserved as the provenance archive.
        assertThat(persisted)
                .allMatch(tooth -> tooth.getToothNotes() != null
                        && tooth.getToothNotes().contains("۱۶، ۲۶، ۳۶"));
    }

    @Test
    void migrationIsIdempotent() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());
        TreatmentSessionResponseDto session = newSession(patient.getId());
        setLegacyTeeth(session.getId(), "36 46");

        migrator.migrateTreatedTeeth();
        migrator.migrateTreatedTeeth();

        assertThat(treatmentSessionService.findTeeth(session.getId())).hasSize(2);
    }

    @Test
    void unparseableLegacyValuesAreKeptForManualReview() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());
        TreatmentSessionResponseDto session = newSession(patient.getId());
        setLegacyTeeth(session.getId(), "دندان عقل چپ");

        migrator.migrateTreatedTeeth();

        // No partial migration — the value stays in its legacy column.
        assertThat(treatmentSessionService.findTeeth(session.getId())).isEmpty();

        TreatmentSession reloaded =
                sessionRepository.findById(session.getId()).orElseThrow();
        assertThat(reloaded.getTreatedTeeth()).isEqualTo("دندان عقل چپ");
    }

    @Test
    void sessionsWithNormalizedTeethAreNeverTouched() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());
        TreatmentSessionResponseDto session = newSession(patient.getId());

        treatmentSessionService.addTeeth(session.getId(), List.of(
                TreatmentSessionToothRequestDto.builder()
                        .quadrant(ToothQuadrant.LOWER_RIGHT)
                        .toothNumber(7)
                        .toothTreatmentDescription("عصب‌کشی")
                        .build()));

        setLegacyTeeth(session.getId(), "36");

        migrator.migrateTreatedTeeth();

        var persisted = treatmentSessionService.findTeeth(session.getId());
        assertThat(persisted).hasSize(1);
        assertThat(persisted.get(0).getQuadrant()).isEqualTo(ToothQuadrant.LOWER_RIGHT);
        assertThat(persisted.get(0).getToothNumber()).isEqualTo(7);
    }

    @Test
    void statusBackfillMarksTreatedSessionsCompleted() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());

        // A legacy session with real treatment data (cost + text) and
        // a NULL status — the pre-status-migration shape.
        TreatmentSessionResponseDto treated = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(java.math.BigDecimal.valueOf(2_000_000))
                        .paidAmount(java.math.BigDecimal.ZERO)
                        .treatmentDescription("درمان ریشه")
                        .build());
        TreatmentSession treatedEntity =
                sessionRepository.findById(treated.getId()).orElseThrow();
        treatedEntity.setStatus(null);
        sessionRepository.save(treatedEntity);

        // A bare reservation-shaped legacy session: no cost, no text.
        TreatmentSessionResponseDto bare = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(java.math.BigDecimal.ZERO)
                        .paidAmount(java.math.BigDecimal.ZERO)
                        .treatmentDescription("")
                        .chiefComplaint("")
                        .doctorNotes("")
                        .build());
        TreatmentSession bareEntity =
                sessionRepository.findById(bare.getId()).orElseThrow();
        bareEntity.setStatus(null);
        sessionRepository.save(bareEntity);

        // A session whose status is already set must stay untouched.
        TreatmentSessionResponseDto modern = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(java.math.BigDecimal.valueOf(100))
                        .build());
        TreatmentSession modernEntity =
                sessionRepository.findById(modern.getId()).orElseThrow();
        modernEntity.setStatus(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.NO_SHOW);
        sessionRepository.save(modernEntity);

        migrator.migrateSessionStatuses();

        assertThat(sessionRepository.findById(treated.getId()).orElseThrow()
                .getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.COMPLETED);
        assertThat(sessionRepository.findById(bare.getId()).orElseThrow()
                .getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.SCHEDULED);
        assertThat(sessionRepository.findById(modern.getId()).orElseThrow()
                .getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.NO_SHOW);

        // Idempotent: a second run changes nothing.
        migrator.migrateSessionStatuses();
        assertThat(sessionRepository.findById(treated.getId()).orElseThrow()
                .getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.COMPLETED);
    }
}
