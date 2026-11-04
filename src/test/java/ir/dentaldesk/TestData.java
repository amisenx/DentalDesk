package ir.dentaldesk;

import ir.dentaldesk.dto.DentalRecordCreateDto;
import ir.dentaldesk.dto.PatientCreateDto;
import ir.dentaldesk.dto.PatientRegistrationDto;
import ir.dentaldesk.dto.TreatmentSessionCreateDto;
import ir.dentaldesk.model.enumeration.Gender;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Reusable builders producing valid DTO instances for tests.
 */
public final class TestData {

    private static final AtomicLong MOBILE_SUFFIX = new AtomicLong(100_000_000L);

    private TestData() {
    }

    public static String uniqueMobile() {
        return "0912" + String.format("%07d", MOBILE_SUFFIX.incrementAndGet() % 10_000_000L);
    }

    /**
     * A fully valid patient registration payload; the dental record has
     * all required booleans set to false and a null record number (so
     * the backend generates one).
     */
    public static PatientRegistrationDto validRegistration() {

        return PatientRegistrationDto.builder()
                .patient(PatientCreateDto.builder()
                        .firstName("سارا")
                        .lastName("احمدی")
                        .mobileNumber(uniqueMobile())
                        .gender(Gender.FEMALE)
                        .birthDate(LocalDate.of(1995, 4, 15))
                        .build())
                .dentalRecord(allFlagsOff()
                        .build())
                .build();
    }

    public static DentalRecordCreateDto.DentalRecordCreateDtoBuilder allFlagsOff() {

        return DentalRecordCreateDto.builder()
                .hasDrugAllergy(false)
                .hasFoodAllergy(false)
                .heartDisease(false)
                .highBloodPressure(false)
                .diabetes(false)
                .hepatitis(false)
                .hiv(false)
                .thyroidDisease(false)
                .bleedingDisorder(false)
                .kidneyDisease(false)
                .pregnancy(false)
                .smoker(false)
                .previousSurgery(false)
                .orthodonticHistory(false)
                .implantHistory(false)
                .prosthesisHistory(false)
                .scalingHistory(false)
                .rootCanalHistory(false)
                .gumSurgeryHistory(false)
                .jawJointProblem(false)
                .teethGrinding(false);
    }

    public static TreatmentSessionCreateDto.TreatmentSessionCreateDtoBuilder validSession(Long patientId) {

        return TreatmentSessionCreateDto.builder()
                .patientId(patientId)
                // Always strictly in the future: the API rejects past or
                // current date/times for new reservations.
                .treatmentDate(LocalDateTime.now().plusDays(1).with(LocalTime.NOON))
                .sessionCost(java.math.BigDecimal.valueOf(1_000_000))
                .paidAmount(java.math.BigDecimal.ZERO);
    }
}
