package ir.dentaldesk.service.impl;

import ir.dentaldesk.AbstractIntegrationTest;
import ir.dentaldesk.TestData;
import ir.dentaldesk.dto.PatientCreateDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.PatientRegistrationDto;
import ir.dentaldesk.dto.TreatmentSessionCreateDto;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionUpdateDto;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.TreatmentSession;
import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import ir.dentaldesk.repository.DentalRecordRepository;
import ir.dentaldesk.repository.TreatmentSessionRepository;
import ir.dentaldesk.service.PatientService;
import ir.dentaldesk.service.TreatmentSessionService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class TreatmentSessionServiceImplTests extends AbstractIntegrationTest {

    @Autowired
    private TreatmentSessionService treatmentSessionService;

    @Autowired
    private PatientService patientService;

    @Autowired
    private TreatmentSessionRepository treatmentSessionRepository;

    @Autowired
    private DentalRecordRepository dentalRecordRepository;

    private PatientResponseDto registerPatient() {
        return patientService.save(TestData.validRegistration());
    }

    private TreatmentSessionResponseDto createSession(
            Long patientId, long cost, long paid) {

        return treatmentSessionService.createSession(
                TestData.validSession(patientId)
                        .sessionCost(BigDecimal.valueOf(cost))
                        .paidAmount(BigDecimal.valueOf(paid))
                        .build());
    }

    @Test
    void createAssignsSequentialSessionNumbersPerRecord() {

        PatientResponseDto patient = registerPatient();

        TreatmentSessionResponseDto first = createSession(patient.getId(), 2_000_000, 500_000);
        TreatmentSessionResponseDto second = createSession(patient.getId(), 1_000_000, 1_000_000);

        assertThat(first.getSessionNumber()).isEqualTo(1);
        assertThat(second.getSessionNumber()).isEqualTo(2);
        assertThat(first.getRemainingAmount()).isEqualByComparingTo("1500000");
        assertThat(second.getRemainingAmount()).isEqualByComparingTo("0");
    }

    // ------------------------------------------------- reservation & visit

    @Test
    void reservationBooksOnlyDateAndTimeWithoutCost() {

        PatientResponseDto patient = registerPatient();

        // A fresh reservation: date + time, nothing else. No cost may
        // be required or invented at this stage.
        TreatmentSessionResponseDto reservation = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(null)
                        .paidAmount(null)
                        .build());

        assertThat(reservation.getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.SCHEDULED);
        assertThat(reservation.getSessionCost()).isEqualByComparingTo("0");
        assertThat(reservation.getPaidAmount()).isEqualByComparingTo("0");
        assertThat(reservation.getRemainingAmount()).isEqualByComparingTo("0");

        // Future appointments are allowed — the date may lie ahead.
        TreatmentSessionResponseDto future = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(null)
                        .paidAmount(null)
                        .treatmentDate(LocalDateTime.now().plusDays(30))
                        .build());
        assertThat(future.getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.SCHEDULED);

        // A reservation without cost adds nothing to the record debt.
        PatientResponseDto refreshed = patientService.findById(patient.getId());
        assertThat(refreshed.getDentalRecord().getTotalCost()).isEqualByComparingTo("0");
        assertThat(refreshed.getDentalRecord().getTotalDebt()).isEqualByComparingTo("0");
    }

    @Test
    void visitRecordsStatusCostAndDebt() {

        PatientResponseDto patient = registerPatient();

        TreatmentSessionResponseDto reservation = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(null)
                        .paidAmount(null)
                        .build());

        // The patient arrives and is treated: status, cost and
        // payment are recorded in the same update.
        TreatmentSessionResponseDto visit = treatmentSessionService.updateSession(
                reservation.getId(),
                TreatmentSessionUpdateDto.builder()
                        .status(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.COMPLETED)
                        .sessionCost(BigDecimal.valueOf(1_500_000))
                        .paidAmount(BigDecimal.valueOf(600_000))
                        .treatmentDescription("پرکردن دو دندان")
                        .build());

        assertThat(visit.getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.COMPLETED);
        assertThat(visit.getSessionCost()).isEqualByComparingTo("1500000");
        assertThat(visit.getPaidAmount()).isEqualByComparingTo("600000");
        assertThat(visit.getRemainingAmount()).isEqualByComparingTo("900000");

        // Record debt follows the session remaining via the existing
        // recalculation logic.
        PatientResponseDto refreshed = patientService.findById(patient.getId());
        assertThat(refreshed.getDentalRecord().getTotalDebt()).isEqualByComparingTo("900000");
    }

    @Test
    void visitCanRecordCancelledAndNoShowStatuses() {

        PatientResponseDto patient = registerPatient();

        TreatmentSessionResponseDto cancelled = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(null)
                        .paidAmount(null)
                        .build());

        cancelled = treatmentSessionService.updateSession(
                cancelled.getId(),
                TreatmentSessionUpdateDto.builder()
                        .status(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.CANCELLED)
                        .build());
        assertThat(cancelled.getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.CANCELLED);

        TreatmentSessionResponseDto noShow = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(null)
                        .paidAmount(null)
                        .build());
        noShow = treatmentSessionService.updateSession(
                noShow.getId(),
                TreatmentSessionUpdateDto.builder()
                        .status(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.NO_SHOW)
                        .build());
        assertThat(noShow.getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.NO_SHOW);

        // Without a cost these statuses add no debt.
        PatientResponseDto refreshed = patientService.findById(patient.getId());
        assertThat(refreshed.getDentalRecord().getTotalDebt()).isEqualByComparingTo("0");
    }

    @Test
    void createRejectsUnknownPatient() {

        assertThatThrownBy(() -> createSession(999L, 100, 0))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("patient.not.found");
    }

    @Test
    void createKeepsRecordTotalsInSync() {

        PatientResponseDto patient = registerPatient();

        createSession(patient.getId(), 2_500_000, 1_000_000);
        createSession(patient.getId(), 500_000, 500_000);

        PatientResponseDto refreshed = patientService.findById(patient.getId());

        assertThat(refreshed.getDentalRecord().getTotalCost()).isEqualByComparingTo("3000000");
        assertThat(refreshed.getDentalRecord().getTotalPaid()).isEqualByComparingTo("1500000");
        assertThat(refreshed.getDentalRecord().getTotalDebt()).isEqualByComparingTo("1500000");
    }

    @Test
    void updateRecalculatesTotals() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 1_000_000, 400_000);

        TreatmentSessionResponseDto updated = treatmentSessionService.updateSession(
                session.getId(),
                TreatmentSessionUpdateDto.builder()
                        .sessionCost(BigDecimal.valueOf(1_200_000))
                        .paidAmount(BigDecimal.valueOf(600_000))
                        .build());

        assertThat(updated.getRemainingAmount()).isEqualByComparingTo("600000");

        PatientResponseDto refreshed = patientService.findById(patient.getId());
        assertThat(refreshed.getDentalRecord().getTotalCost()).isEqualByComparingTo("1200000");
        assertThat(refreshed.getDentalRecord().getTotalPaid()).isEqualByComparingTo("600000");
        assertThat(refreshed.getDentalRecord().getTotalDebt()).isEqualByComparingTo("600000");
    }

    @Test
    void deleteRecalculatesTotals() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto first = createSession(patient.getId(), 1_000_000, 0);
        createSession(patient.getId(), 500_000, 500_000);

        treatmentSessionService.deleteSession(first.getId());

        PatientResponseDto refreshed = patientService.findById(patient.getId());

        assertThat(refreshed.getDentalRecord().getTotalCost()).isEqualByComparingTo("500000");
        assertThat(refreshed.getDentalRecord().getTotalPaid()).isEqualByComparingTo("500000");
        assertThat(refreshed.getDentalRecord().getTotalDebt()).isEqualByComparingTo("0");

        assertThat(treatmentSessionService.findByPatient(patient.getId())).hasSize(1);
    }

    @Test
    void paidMoreThanCostClampsRemainingAtZero() {

        PatientResponseDto patient = registerPatient();

        TreatmentSessionResponseDto session = createSession(patient.getId(), 100, 500);

        assertThat(session.getRemainingAmount()).isEqualByComparingTo("0");

        PatientResponseDto refreshed = patientService.findById(patient.getId());
        assertThat(refreshed.getDentalRecord().getTotalDebt()).isEqualByComparingTo("0");
    }

    @Test
    void findByPatientReturnsNewestFirstWithPatientInfo() {

        PatientResponseDto patient = registerPatient();

        TreatmentSessionResponseDto session = createSession(patient.getId(), 1, 0);

        List<TreatmentSessionResponseDto> sessions =
                treatmentSessionService.findByPatient(patient.getId());

        assertThat(sessions).hasSize(1);
        assertThat(sessions.get(0).getPatientFullName()).isEqualTo(patient.getFullName());
        assertThat(sessions.get(0).getRecordNumber())
                .isEqualTo(patient.getDentalRecord().getRecordNumber());
        assertThat(sessions.get(0).getDentalRecordId())
                .isEqualTo(patient.getDentalRecord().getId());
    }

    @Test
    void calculateSessionDebtReturnsOutstandingAmount() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 750_000, 250_000);

        BigDecimal debt = treatmentSessionService.calculateSessionDebt(session.getId());

        assertThat(debt).isEqualByComparingTo("500000");
    }

    @Test
    void findByRecordListsSessionsOrderedByNumber() {

        PatientResponseDto patient = registerPatient();

        createSession(patient.getId(), 1, 0);
        createSession(patient.getId(), 2, 0);

        List<TreatmentSessionResponseDto> byRecord = treatmentSessionService
                .findByDentalRecord(patient.getDentalRecord().getId());

        assertThat(byRecord)
                .extracting(TreatmentSessionResponseDto::getSessionNumber)
                .containsExactly(1, 2);
    }

    @Test
    void createSessionWithoutPaidAmountDefaultsToZero() {

        PatientResponseDto patient = registerPatient();

        TreatmentSessionResponseDto session = treatmentSessionService.createSession(
                TreatmentSessionCreateDto.builder()
                        .patientId(patient.getId())
                        .treatmentDate(LocalDateTime.now().plusDays(1).with(LocalTime.NOON))
                        .sessionCost(BigDecimal.valueOf(300_000))
                        .build());

        assertThat(session.getPaidAmount()).isEqualByComparingTo("0");
        assertThat(session.getRemainingAmount()).isEqualByComparingTo("300000");
    }

    @Test
    void operationsOnUnknownSessionFail() {

        assertThatThrownBy(() -> treatmentSessionService.findById(77L))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("treatment.session.not.found");

        assertThatThrownBy(() -> treatmentSessionService.deleteSession(77L))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("treatment.session.not.found");
    }

    // ------------------------------------------------------------------- teeth

    private static ir.dentaldesk.dto.TreatmentSessionToothRequestDto tooth(
            ir.dentaldesk.model.enumeration.ToothQuadrant quadrant, int number) {

        return ir.dentaldesk.dto.TreatmentSessionToothRequestDto.builder()
                .quadrant(quadrant)
                .toothNumber(number)
                .toothTreatmentDescription("پرکردن")
                .build();
    }

    @Test
    void addTeethCreatesRowsWithoutTouchingFinancials() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 1_000_000, 400_000);

        var created = treatmentSessionService.addTeeth(session.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3),
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.LOWER_LEFT, 6)));

        assertThat(created).hasSize(2);
        assertThat(treatmentSessionService.findTeeth(session.getId()))
                .hasSize(2);

        // Financials are session-level and must stay untouched by tooth
        // management.
        TreatmentSessionResponseDto refreshed =
                treatmentSessionService.findById(session.getId());
        assertThat(refreshed.getSessionCost()).isEqualByComparingTo("1000000");
        assertThat(refreshed.getPaidAmount()).isEqualByComparingTo("400000");

        PatientResponseDto refreshedPatient = patientService.findById(patient.getId());
        assertThat(refreshedPatient.getDentalRecord().getTotalCost())
                .isEqualByComparingTo("1000000");
    }

    @Test
    void addTeethRejectsDuplicatesInOneRequestAndPersisted() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 100, 0);

        // Duplicates inside one request.
        assertThatThrownBy(() -> treatmentSessionService.addTeeth(session.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3),
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3))))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("tooth.duplicate");

        // Persisted duplicate.
        treatmentSessionService.addTeeth(session.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)));

        assertThatThrownBy(() -> treatmentSessionService.addTeeth(session.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3))))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("tooth.duplicate");
    }

    @Test
    void addTeethRequiresNonEmptyList() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 100, 0);

        assertThatThrownBy(() ->
                treatmentSessionService.addTeeth(session.getId(), List.of()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("tooth.list.required");
    }

    @Test
    void updateToothChangesDescriptionAndNotesButNotIdentity() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 100, 0);

        var created = treatmentSessionService.addTeeth(session.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)))
                .get(0);

        var updated = treatmentSessionService.updateTooth(
                session.getId(),
                created.getId(),
                ir.dentaldesk.dto.TreatmentSessionToothRequestDto.builder()
                        .quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT)
                        .toothNumber(3)
                        .toothTreatmentDescription("عصب‌کشی کامل")
                        .toothNotes("نیاز به روکش")
                        .build());

        assertThat(updated.getToothTreatmentDescription()).isEqualTo("عصب‌کشی کامل");
        assertThat(updated.getToothNotes()).isEqualTo("نیاز به روکش");

        // Identity mismatch is rejected: quadrant and number are immutable.
        assertThatThrownBy(() -> treatmentSessionService.updateTooth(
                        session.getId(),
                        created.getId(),
                        ir.dentaldesk.dto.TreatmentSessionToothRequestDto.builder()
                                .quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.LOWER_LEFT)
                                .toothNumber(3)
                                .build()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("tooth.mismatch");
    }

    @Test
    void toothOperationsCheckSessionOwnership() {

        PatientResponseDto first = registerPatient();
        PatientResponseDto second = registerPatient();
        TreatmentSessionResponseDto sessionA = createSession(first.getId(), 100, 0);
        TreatmentSessionResponseDto sessionB = createSession(second.getId(), 100, 0);

        var toothInA = treatmentSessionService.addTeeth(sessionA.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)))
                .get(0);

        // The tooth of session A cannot be addressed via session B.
        assertThatThrownBy(() -> treatmentSessionService.updateTooth(
                        sessionB.getId(), toothInA.getId(),
                        ir.dentaldesk.dto.TreatmentSessionToothRequestDto.builder()
                                .quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT)
                                .toothNumber(3)
                                .build()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("tooth.not.found");

        assertThatThrownBy(() -> treatmentSessionService.deleteTooth(
                        sessionB.getId(), toothInA.getId()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("tooth.not.found");
    }

    @Test
    void deleteToothRemovesOnlyThatTooth() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 100, 0);

        treatmentSessionService.addTeeth(session.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)));
        var second = treatmentSessionService.addTeeth(session.getId(), List.of(
                        tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.LOWER_LEFT, 6)))
                .stream()
                .filter(t -> t.getToothNumber() == 6)
                .findFirst()
                .orElseThrow();

        treatmentSessionService.deleteTooth(session.getId(), second.getId());

        var remaining = treatmentSessionService.findTeeth(session.getId());
        assertThat(remaining).hasSize(1);
        assertThat(remaining.get(0).getToothNumber()).isEqualTo(3);
    }

    @Test
    void sameToothAcrossSessionsIsAllowedAndHistoryShowsBoth() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto first = createSession(patient.getId(), 100, 0);
        TreatmentSessionResponseDto second = createSession(patient.getId(), 100, 0);

        // The same tooth can be treated again in a later session.
        treatmentSessionService.addTeeth(first.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)));
        treatmentSessionService.addTeeth(second.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)));

        var history = treatmentSessionService.findToothHistory(
                patient.getId(),
                ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT,
                3);

        assertThat(history).hasSize(2);
        // Newest session first.
        assertThat(history.get(0).getSessionId()).isEqualTo(second.getId());
    }

    @Test
    void deleteSessionRemovesItsTeeth() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 100, 0);

        var tooth = treatmentSessionService.addTeeth(session.getId(), List.of(
                tooth(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)))
                .get(0);

        treatmentSessionService.deleteSession(session.getId());

        assertThatThrownBy(() ->
                treatmentSessionService.findTeeth(session.getId()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("treatment.session.not.found");

        assertThatThrownBy(() -> treatmentSessionService.findToothImages(
                        session.getId(), tooth.getId()))
                .isInstanceOf(BusinessException.class);
    }

    // ---------------------------------------------- search & daily plan

    private PatientResponseDto registerNamedPatient(String first, String last) {

        return patientService.save(PatientRegistrationDto.builder()
                .patient(PatientCreateDto.builder()
                        .firstName(first)
                        .lastName(last)
                        .mobileNumber(TestData.uniqueMobile())
                        .birthDate(LocalDate.of(1990, 1, 1))
                        .build())
                .dentalRecord(TestData.allFlagsOff().build())
                .build());
    }

    private TreatmentSessionResponseDto sessionAt(
            Long patientId,
            LocalDateTime when,
            long cost,
            TreatmentSessionStatus status
    ) {

        // Fixture builder, not a rule test: rows are persisted straight
        // through the repository so any date/status combination can be
        // arranged. @PrePersist stamps createdAt with "now", which is
        // after a past treatment date; callers that model an advance
        // booking must move createdAt back themselves.
        var record = dentalRecordRepository.findByPatientId(patientId).orElseThrow();
        var entity = TreatmentSession.builder()
                .dentalRecord(record)
                .treatmentDate(when)
                .sessionCost(BigDecimal.valueOf(cost))
                .paidAmount(BigDecimal.ZERO)
                .status(status)
                .build();
        var saved = treatmentSessionRepository.save(entity);
        return TreatmentSessionResponseDto.builder()
                .id(saved.getId())
                .sessionNumber(saved.getSessionNumber())
                .treatmentDate(when)
                .status(status)
                .build();
    }

    @Test
    void searchFindsSessionsByPatientName() {

        PatientResponseDto maryam = registerNamedPatient("مریم", "رضایی");
        PatientResponseDto ali = registerNamedPatient("علی", "محمدی");

        sessionAt(maryam.getId(), LocalDateTime.now().minusDays(2), 100, TreatmentSessionStatus.COMPLETED);
        sessionAt(ali.getId(), LocalDateTime.now().minusDays(1), 200, TreatmentSessionStatus.COMPLETED);

        // Substring of the first name.
        List<TreatmentSessionResponseDto> byFirst =
                treatmentSessionService.search(null, null, null, "مریم", null);
        assertThat(byFirst).hasSize(1);
        assertThat(byFirst.get(0).getPatientId()).isEqualTo(maryam.getId());

        // Substring of the last name.
        List<TreatmentSessionResponseDto> byLast =
                treatmentSessionService.search(null, null, null, "رضا", null);
        assertThat(byLast).hasSize(1);
        assertThat(byLast.get(0).getPatientId()).isEqualTo(maryam.getId());

        // No criterion at all returns everything.
        List<TreatmentSessionResponseDto> all =
                treatmentSessionService.search(null, null, null, null, null);
        assertThat(all.size()).isGreaterThanOrEqualTo(2);
    }

    @Test
    void searchFiltersByDateWindowAndStatus() {

        PatientResponseDto patient = registerPatient();

        LocalDateTime threeDaysAgo = LocalDateTime.now().minusDays(3);
        LocalDateTime yesterday = LocalDateTime.now().minusDays(1);

        sessionAt(patient.getId(), threeDaysAgo, 100, TreatmentSessionStatus.COMPLETED);
        sessionAt(patient.getId(), yesterday, 200, TreatmentSessionStatus.CANCELLED);
        sessionAt(patient.getId(), yesterday, 300, TreatmentSessionStatus.COMPLETED);

        // Window of just "yesterday".
        List<TreatmentSessionResponseDto> window = treatmentSessionService.search(
                LocalDate.now().minusDays(1),
                LocalDate.now().minusDays(1),
                null, null, null);
        assertThat(window).hasSize(2);
        assertThat(window.stream().map(TreatmentSessionResponseDto::getStatus))
                .containsExactlyInAnyOrder(
                        TreatmentSessionStatus.CANCELLED,
                        TreatmentSessionStatus.COMPLETED);

        // Window + status combined.
        List<TreatmentSessionResponseDto> windowAndStatus = treatmentSessionService.search(
                LocalDate.now().minusDays(1),
                LocalDate.now().minusDays(1),
                null, null,
                TreatmentSessionStatus.COMPLETED);
        assertThat(windowAndStatus).hasSize(1);
        assertThat(windowAndStatus.get(0).getStatus())
                .isEqualTo(TreatmentSessionStatus.COMPLETED);

        // Status alone.
        List<TreatmentSessionResponseDto> cancelled = treatmentSessionService.search(
                null, null, null, null, TreatmentSessionStatus.CANCELLED);
        assertThat(cancelled).hasSize(1);
        assertThat(cancelled.get(0).getStatus()).isEqualTo(TreatmentSessionStatus.CANCELLED);
    }

    @Test
    void searchNormalizesPersianDigitsInRecordNumber() {

        PatientResponseDto patient = registerPatient();
        sessionAt(patient.getId(), LocalDateTime.now().minusDays(1), 100,
                TreatmentSessionStatus.COMPLETED);

        String recordNumber = patientService
                .findById(patient.getId())
                .getDentalRecord()
                .getRecordNumber();

        // Convert the ASCII digits of the stored number to Persian
        // digits — the search must still find it.
        StringBuilder persianTyped = new StringBuilder();
        for (char c : recordNumber.toCharArray()) {
            persianTyped.append(
                    Character.isDigit(c) ? (char) ('\u06F0' + (c - '0')) : c);
        }

        List<TreatmentSessionResponseDto> found = treatmentSessionService.search(
                null, null, persianTyped.toString(), null, null);

        assertThat(found).hasSize(1);
        assertThat(found.get(0).getPatientId()).isEqualTo(patient.getId());
    }

    @Test
    void findByDayReturnsOnlyThatDayChronologically() {

        PatientResponseDto patient = registerPatient();

        sessionAt(patient.getId(), LocalDate.now().atTime(15, 0), 100,
                TreatmentSessionStatus.COMPLETED);
        sessionAt(patient.getId(), LocalDate.now().atTime(9, 30), 200,
                TreatmentSessionStatus.SCHEDULED);
        sessionAt(patient.getId(), LocalDate.now().minusDays(1).atTime(10, 0), 300,
                TreatmentSessionStatus.COMPLETED);

        List<TreatmentSessionResponseDto> day =
                treatmentSessionService.findByDay(LocalDate.now());

        assertThat(day).hasSize(2);
        assertThat(day.get(0).getTreatmentDate().toLocalTime())
                .isEqualTo(LocalTime.of(9, 30));
        assertThat(day.get(1).getTreatmentDate().toLocalTime())
                .isEqualTo(LocalTime.of(15, 0));
    }

    // ---------------------------------------------- automatic no-show sweep

    @Test
    void overdueSweepRespectsTheThirtyMinuteGraceWindow() {

        PatientResponseDto patient = registerPatient();

        // Reserved for 10:00 — at 10:35 the grace window is over.
        TreatmentSessionResponseDto wellPastGrace = bookedAhead(
                patient.getId(),
                LocalDateTime.now().minus(TreatmentSessionServiceImpl.NO_SHOW_GRACE)
                        .minusMinutes(5));

        // Reserved 20 minutes ago — still inside the courtesy
        // window: the clinic keeps waiting for the patient.
        TreatmentSessionResponseDto insideGraceWindow = bookedAhead(
                patient.getId(),
                LocalDateTime.now().minusMinutes(20));

        // Reserved 30.5 minutes ago — just past the deadline.
        TreatmentSessionResponseDto justPastGrace = bookedAhead(
                patient.getId(),
                LocalDateTime.now().minus(TreatmentSessionServiceImpl.NO_SHOW_GRACE)
                        .minusSeconds(30));

        int swept = treatmentSessionService.markOverdueReservationsAsNoShow();

        assertThat(swept).isEqualTo(2);

        assertThat(treatmentSessionService
                .findById(wellPastGrace.getId())
                .getStatus())
                .isEqualTo(TreatmentSessionStatus.NO_SHOW);

        assertThat(treatmentSessionService
                .findById(insideGraceWindow.getId())
                .getStatus())
                .isEqualTo(TreatmentSessionStatus.SCHEDULED);

        assertThat(treatmentSessionService
                .findById(justPastGrace.getId())
                .getStatus())
                .isEqualTo(TreatmentSessionStatus.NO_SHOW);

        // Idempotent: a second sweep finds nothing new.
        assertThat(treatmentSessionService.markOverdueReservationsAsNoShow())
                .isZero();
    }

    @Test
    void overdueSweepNeverTouchesManuallySetSessions() {

        PatientResponseDto patient = registerPatient();

        TreatmentSessionResponseDto inProgress = sessionAt(
                patient.getId(),
                LocalDateTime.now().minusMinutes(45),
                0,
                TreatmentSessionStatus.IN_PROGRESS);

        TreatmentSessionResponseDto futureReservation = sessionAt(
                patient.getId(),
                LocalDateTime.now().plusDays(1),
                0,
                TreatmentSessionStatus.SCHEDULED);

        TreatmentSessionResponseDto completedPastSession = sessionAt(
                patient.getId(),
                LocalDateTime.now().minusHours(1),
                500,
                TreatmentSessionStatus.COMPLETED);

        int swept = treatmentSessionService.markOverdueReservationsAsNoShow();

        // The in-progress session was set manually — the sweep must
        // not second-guess it, even 45 minutes in.
        assertThat(swept).isZero();

        assertThat(treatmentSessionService
                .findById(inProgress.getId())
                .getStatus())
                .isEqualTo(TreatmentSessionStatus.IN_PROGRESS);

        assertThat(treatmentSessionService
                .findById(futureReservation.getId())
                .getStatus())
                .isEqualTo(TreatmentSessionStatus.SCHEDULED);

        assertThat(treatmentSessionService
                .findById(completedPastSession.getId())
                .getStatus())
                .isEqualTo(TreatmentSessionStatus.COMPLETED);
    }

    // ------------------------------------------- reservation date rules

    @Test
    void createAcceptsPastPresentAndFutureDates() {

        PatientResponseDto patient = registerPatient();
        var dto = TestData.validSession(patient.getId());

        LocalDateTime pastDay = LocalDateTime.now().minusDays(1).withNano(0);
        LocalDateTime now = LocalDateTime.now().withNano(0);
        LocalDateTime earlierToday = LocalDateTime.now().minusMinutes(5).withNano(0);
        LocalDateTime laterToday = LocalDateTime.now().plusHours(3).withNano(0);
        LocalDateTime future = LocalDateTime.now().plusDays(7).withNano(0);

        assertThat(treatmentSessionService.createSession(
                dto.treatmentDate(pastDay).build()).getTreatmentDate())
                .isEqualTo(pastDay);
        assertThat(treatmentSessionService.createSession(
                dto.treatmentDate(now).build()).getTreatmentDate())
                .isEqualTo(now);
        assertThat(treatmentSessionService.createSession(
                dto.treatmentDate(earlierToday).build()).getTreatmentDate())
                .isEqualTo(earlierToday);
        assertThat(treatmentSessionService.createSession(
                dto.treatmentDate(laterToday).build()).getTreatmentDate())
                .isEqualTo(laterToday);
        assertThat(treatmentSessionService.createSession(
                dto.treatmentDate(future).build()).getTreatmentDate())
                .isEqualTo(future);
    }

    @Test
    void pastSessionCreatedAfterTheFactStaysScheduled() {

        PatientResponseDto patient = registerPatient();
        LocalDateTime past = LocalDateTime.now().minusDays(3).withNano(0);

        TreatmentSessionResponseDto created = treatmentSessionService.createSession(
                TestData.validSession(patient.getId()).treatmentDate(past).build());

        assertThat(created.getStatus()).isEqualTo(TreatmentSessionStatus.SCHEDULED);
        assertThat(treatmentSessionService.markOverdueReservationsAsNoShow()).isZero();
        assertThat(treatmentSessionService.findById(created.getId()).getStatus())
                .isEqualTo(TreatmentSessionStatus.SCHEDULED);
        assertThat(treatmentSessionService.findById(created.getId()).getTreatmentDate())
                .isEqualTo(past);
    }

    /**
     * An advance booking: the row is stored with a treatment date in
     * the past and a createdAt from before that appointment, which is
     * what the no-show sweep looks for.
     */
    private TreatmentSessionResponseDto bookedAhead(Long patientId, LocalDateTime when) {
        TreatmentSessionResponseDto created = sessionAt(
                patientId, when, 0, TreatmentSessionStatus.SCHEDULED);
        TreatmentSession row = treatmentSessionRepository.findById(created.getId()).orElseThrow();
        row.setCreatedAt(when.minusDays(1));
        treatmentSessionRepository.save(row);
        return created;
    }

    @Test
    void updateAcceptsPastDateForScheduledAndRecordedSessions() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session =
                createSession(patient.getId(), 1_000_000, 0);

        LocalDateTime past = LocalDateTime.now().minusHours(2).withNano(0);
        TreatmentSessionResponseDto moved = treatmentSessionService.updateSession(
                session.getId(),
                TreatmentSessionUpdateDto.builder()
                        .treatmentDate(past)
                        .build());
        assertThat(moved.getStatus()).isEqualTo(TreatmentSessionStatus.SCHEDULED);
        assertThat(moved.getTreatmentDate()).isEqualTo(past);

        LocalDateTime visit = past.minusHours(1);
        TreatmentSessionResponseDto done = treatmentSessionService.updateSession(
                session.getId(),
                TreatmentSessionUpdateDto.builder()
                        .status(TreatmentSessionStatus.COMPLETED)
                        .treatmentDate(visit)
                        .build());
        assertThat(done.getStatus()).isEqualTo(TreatmentSessionStatus.COMPLETED);
        assertThat(done.getTreatmentDate()).isEqualTo(visit);
    }

    // --------------------------------------------------------- soft delete

    @Test
    void softDeletedSessionDisappearsFromEveryViewButStaysInTheDatabase() {

        PatientResponseDto patient = registerPatient();
        TreatmentSessionResponseDto session = createSession(patient.getId(), 1_000_000, 500_000);

        treatmentSessionService.deleteSession(session.getId());

        // Invisible through the API…
        assertThatThrownBy(() -> treatmentSessionService.findById(session.getId()))
                .isInstanceOf(BusinessException.class);
        assertThat(treatmentSessionService.findByPatient(patient.getId())).isEmpty();
        assertThat(treatmentSessionService.search(null, null, null, null, null)).isEmpty();
        assertThat(treatmentSessionService.findByDay(LocalDate.now())).isEmpty();

        // …but the row is still there, flagged — soft delete.
        TreatmentSession row = treatmentSessionRepository.findById(session.getId()).orElseThrow();
        assertThat(row.getIsDeleted()).isTrue();
    }

    @Test
    void deletingAPatientHidesTheirSessionsFromSearchAndDayList() {

        PatientResponseDto patient = registerPatient();
        createSession(patient.getId(), 0, 0);
        assertThat(treatmentSessionService.search(null, null, null, null, null)).hasSize(1);

        patientService.delete(patient.getId());

        assertThat(treatmentSessionService.search(null, null, null, null, null)).isEmpty();
        assertThat(treatmentSessionService.findByDay(LocalDate.now())).isEmpty();
        assertThatThrownBy(() -> treatmentSessionService.findByPatient(patient.getId()))
                .isInstanceOf(BusinessException.class)
                .extracting(e -> ((BusinessException) e).getErrorKey())
                .isEqualTo("patient.not.found");
    }
}
