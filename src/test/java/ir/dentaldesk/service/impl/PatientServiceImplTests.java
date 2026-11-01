package ir.dentaldesk.service.impl;

import ir.dentaldesk.AbstractIntegrationTest;
import ir.dentaldesk.TestData;
import ir.dentaldesk.dto.PatientRegistrationDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.PatientUpdateDto;
import ir.dentaldesk.dto.PatientUpdateFieldsDto;
import ir.dentaldesk.dto.DentalRecordUpdateDto;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.service.PatientService;
import ir.dentaldesk.service.TreatmentSessionService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class PatientServiceImplTests extends AbstractIntegrationTest {

    @Autowired
    private PatientService patientService;

    @Autowired
    private TreatmentSessionService treatmentSessionService;

    @Test
    void saveGeneratesSequentialRecordNumber() {

        PatientResponseDto first = patientService.save(TestData.validRegistration());
        PatientResponseDto second = patientService.save(TestData.validRegistration());

        assertThat(first.getDentalRecord().getRecordNumber()).isEqualTo("REC-000001");
        assertThat(second.getDentalRecord().getRecordNumber()).isEqualTo("REC-000002");
    }

    @Test
    void saveRejectsDuplicateMobileNumber() {

        PatientRegistrationDto first = TestData.validRegistration();
        patientService.save(first);

        PatientRegistrationDto duplicate = TestData.validRegistration();
        duplicate.getPatient().setMobileNumber(first.getPatient().getMobileNumber());

        assertThatThrownBy(() -> patientService.save(duplicate))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("patient.mobile.exists");
    }

    @Test
    void saveRejectsExplicitTakenRecordNumber() {

        PatientResponseDto saved = patientService.save(TestData.validRegistration());

        PatientRegistrationDto second = TestData.validRegistration();
        second.getDentalRecord().setRecordNumber(saved.getDentalRecord().getRecordNumber());

        assertThatThrownBy(() -> patientService.save(second))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("dental.record.number.exists");
    }

    @Test
    void saveAcceptsExplicitUniqueRecordNumber() {

        PatientRegistrationDto dto = TestData.validRegistration();
        dto.getDentalRecord().setRecordNumber("MANUAL-42");

        PatientResponseDto saved = patientService.save(dto);

        // Manually entered numbers receive the standard REC- prefix,
        // exactly like the automatically generated ones.
        assertThat(saved.getDentalRecord().getRecordNumber())
                .isEqualTo("REC-MANUAL-42");
    }

    @Test
    void saveTrimsCustomRecordNumber() {

        PatientRegistrationDto dto = TestData.validRegistration();
        dto.getDentalRecord().setRecordNumber("  MANUAL-42  ");

        PatientResponseDto saved = patientService.save(dto);

        assertThat(saved.getDentalRecord().getRecordNumber())
                .isEqualTo("REC-MANUAL-42");
    }

    @Test
    void savePrefixesManuallyEnteredRecordNumber() {

        // A manually entered number is displayed in the same format
        // as the automatically generated ones.
        PatientRegistrationDto dto = TestData.validRegistration();
        dto.getDentalRecord().setRecordNumber("12345");

        PatientResponseDto saved = patientService.save(dto);

        assertThat(saved.getDentalRecord().getRecordNumber())
                .isEqualTo("REC-12345");
    }

    @Test
    void saveCanonicalizesAlreadyPrefixedRecordNumber() {

        // An entry that already carries the prefix keeps its value —
        // the prefix itself is always stored in its canonical form.
        PatientRegistrationDto dto = TestData.validRegistration();
        dto.getDentalRecord().setRecordNumber("rec-12345");

        PatientResponseDto saved = patientService.save(dto);

        assertThat(saved.getDentalRecord().getRecordNumber())
                .isEqualTo("REC-12345");
    }

    @Test
    void saveStoresPersianDigitsOfRecordNumberAsEnglish() {

        // The user typed the number with a Persian keyboard layout —
        // the database must still hold plain English digits.
        PatientRegistrationDto dto = TestData.validRegistration();
        dto.getDentalRecord().setRecordNumber("REC-\u06F0\u06F0\u06F7\u06F7\u06F7");

        PatientResponseDto saved = patientService.save(dto);

        assertThat(saved.getDentalRecord().getRecordNumber())
                .isEqualTo("REC-00777");
    }

    @Test
    void saveRejectsTooShortCustomRecordNumber() {

        PatientRegistrationDto dto = TestData.validRegistration();
        dto.getDentalRecord().setRecordNumber("AB");

        assertThatThrownBy(() -> patientService.save(dto))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("dental.record.number.invalid");
    }

    @Test
    void saveRejectsTooLongCustomRecordNumber() {

        PatientRegistrationDto dto = TestData.validRegistration();
        dto.getDentalRecord().setRecordNumber("A".repeat(51));

        assertThatThrownBy(() -> patientService.save(dto))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("dental.record.number.invalid");
    }

    @Test
    void updateChangesFieldsAndKeepsRecordNumber() {

        PatientResponseDto saved = patientService.save(TestData.validRegistration());
        String recordNumber = saved.getDentalRecord().getRecordNumber();

        PatientResponseDto updated = patientService.update(
                PatientUpdateDto.builder()
                        .patientId(saved.getId())
                        .patient(PatientUpdateFieldsDto.builder()
                                .firstName("مریم")
                                .build())
                        .dentalRecord(DentalRecordUpdateDto.builder()
                                .dentalRecordId(saved.getDentalRecord().getId())
                                .hasDrugAllergy(true)
                                .drugAllergyDescription("پنی‌سیلین")
                                .build())
                        .build());

        assertThat(updated.getFirstName()).isEqualTo("مریم");
        assertThat(updated.getFullName()).contains("احمدی");
        assertThat(updated.getDentalRecord().getHasDrugAllergy()).isTrue();
        assertThat(updated.getDentalRecord().getRecordNumber()).isEqualTo(recordNumber);
    }

    @Test
    void deleteSoftDeletesAndHidesPatient() {

        PatientResponseDto saved = patientService.save(TestData.validRegistration());

        patientService.delete(saved.getId());

        assertThatThrownBy(() -> patientService.findById(saved.getId()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("patient.not.found");

        assertThat(patientService.exists(saved.getId())).isFalse();
    }

    @Test
    void searchFindsByPartialMobileNumber() {

        PatientResponseDto saved = patientService.save(TestData.validRegistration());

        Page<PatientResponseDto> page =
                patientService.search(saved.getMobileNumber().substring(4, 9), null, PageRequest.of(0, 20));

        assertThat(page.getContent())
                .extracting(PatientResponseDto::getId)
                .containsExactly(saved.getId());
    }

    @Test
    void findByRecordNumberReturnsPatient() {

        PatientResponseDto saved = patientService.save(TestData.validRegistration());

        PatientResponseDto found = patientService.findByRecordNumber(
                saved.getDentalRecord().getRecordNumber());

        assertThat(found.getId()).isEqualTo(saved.getId());
    }

    @Test
    void findByRecordNumberThrowsForUnknownNumber() {

        assertThatThrownBy(() -> patientService.findByRecordNumber("NOPE"))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("patient.record.number.not.found");
    }

    @Test
    void findAllPagesNonDeletedPatients() {

        for (int i = 0; i < 5; i++) {
            patientService.save(TestData.validRegistration());
        }

        Page<PatientResponseDto> page = patientService.findAll(PageRequest.of(1, 2));

        assertThat(page.getTotalElements()).isEqualTo(5);
        assertThat(page.getContent()).hasSize(2);
    }

    @Test
    void findDebtorsListsOnlyOutstandingBalancesWithGrandTotal() {

        // A debtor: cost 1,000,000, paid 400,000 → 600,000 outstanding.
        PatientResponseDto debtor = patientService.save(TestData.validRegistration());
        treatmentSessionService.createSession(
                TestData.validSession(debtor.getId())
                        .sessionCost(java.math.BigDecimal.valueOf(1_000_000))
                        .paidAmount(java.math.BigDecimal.valueOf(400_000))
                        .build());

        // A settled patient: no outstanding balance, must not appear.
        PatientResponseDto settled = patientService.save(TestData.validRegistration());
        treatmentSessionService.createSession(
                TestData.validSession(settled.getId())
                        .sessionCost(java.math.BigDecimal.valueOf(200_000))
                        .paidAmount(java.math.BigDecimal.valueOf(200_000))
                        .build());

        var debtors = patientService.findDebtors();

        assertThat(debtors.getEntries()).hasSize(1);
        assertThat(debtors.getEntries().get(0).getPatientId())
                .isEqualTo(debtor.getId());
        assertThat(debtors.getEntries().get(0).getTotalDebt())
                .isEqualByComparingTo("600000");
        assertThat(debtors.getGrandTotalDebt()).isEqualByComparingTo("600000");
    }
}
