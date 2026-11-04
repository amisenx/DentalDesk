package ir.dentaldesk.repository;

import ir.dentaldesk.model.DentalRecord;
import ir.dentaldesk.model.Patient;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicLong;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Repository slice test running against a dedicated SQLite database
 * (the schema is recreated from the entities by Hibernate).
 */
@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class PatientRepositoryTest {

    private static final Path TEST_ROOT = createTestRoot();
    private static final AtomicLong DB_COUNTER = new AtomicLong();

    @DynamicPropertySource
    static void dynamicProperties(DynamicPropertyRegistry registry) {

        String dbFile = TEST_ROOT
                .resolve("jpa-test-" + DB_COUNTER.incrementAndGet() + ".db")
                .toAbsolutePath()
                .toString();

        registry.add("spring.datasource.url", () -> "jdbc:sqlite:" + dbFile);
    }

    @Autowired
    private PatientRepository patientRepository;

    @Autowired
    private DentalRecordRepository dentalRecordRepository;

    private Patient persistPatient(String mobile) {

        Patient patient = Patient.builder()
                .firstName("علی")
                .lastName("رضایی")
                .mobileNumber(mobile)
                .build();

        DentalRecord record = DentalRecord.builder().build();
        record.setRecordNumber("REC-" + mobile);
        patient.setDentalRecord(record);
        record.setPatient(patient);

        return patientRepository.save(patient);
    }

    @Test
    void findByIdAndIsDeletedFalseOnlyReturnsLivePatients() {

        Patient patient = persistPatient("09120000001");

        assertThat(patientRepository.findByIdAndIsDeletedFalse(patient.getId())).isPresent();

        patient.setIsDeleted(true);
        patientRepository.save(patient);

        assertThat(patientRepository.findByIdAndIsDeletedFalse(patient.getId())).isEmpty();
        assertThat(patientRepository.existsByIdAndIsDeletedFalse(patient.getId())).isFalse();
        assertThat(patientRepository.findAllByIsDeletedFalse()).isEmpty();
        assertThat(patientRepository.countByIsDeletedFalse()).isZero();
    }

    @Test
    void mobileAndNationalCodeUniquenessHelpersWork() {

        persistPatient("09120000002");

        assertThat(patientRepository.existsByMobileNumberAndIsDeletedFalse("09120000002")).isTrue();
        assertThat(patientRepository.existsByMobileNumberAndIsDeletedFalse("09120000003")).isFalse();
        assertThat(patientRepository.existsByMobileNumberAndIdNotAndIsDeletedFalse("09120000002", 999L)).isTrue();

        assertThat(patientRepository.existsByNationalCodeAndIsDeletedFalse("1234567890")).isFalse();
    }

    @Test
    void findByRecordNumberFetchesRecord() {

        Patient patient = persistPatient("09120000004");

        Optional<Patient> found = patientRepository
                .findByDentalRecord_RecordNumberAndIsDeletedFalse("REC-09120000004");

        assertThat(found).isPresent();
        assertThat(found.get().getDentalRecord().getRecordNumber())
                .isEqualTo("REC-09120000004");
    }

    @Test
    void createdAtBetweenCountsOnlyRange() {

        Patient patient = persistPatient("09120000005");
        patient.setCreatedAt(LocalDateTime.now().minusMonths(3));
        patientRepository.save(patient);

        persistPatient("09120000006");

        long thisMonth = patientRepository.countByIsDeletedFalseAndCreatedAtBetween(
                LocalDate.now().withDayOfMonth(1).atStartOfDay(),
                LocalDateTime.now()
        );

        assertThat(thisMonth).isEqualTo(1);
    }

    @Test
    void dentalRecordRepositorySumsAndMaxIdQueriesWork() {

        persistPatient("09120000007");
        persistPatient("09120000008");

        assertThat(dentalRecordRepository.findMaxId()).isGreaterThanOrEqualTo(2);
        assertThat(dentalRecordRepository.sumTotalDebt()).isEqualByComparingTo("0");
        assertThat(dentalRecordRepository.findByTotalDebtGreaterThanOrderByTotalDebtDesc(
                java.math.BigDecimal.valueOf(-1))).hasSize(2);
    }

    // ------------------------------------------------------ keyword search

    @Test
    void searchMatchesNameMobileNationalCodeAndRecordNumber() {

        Patient patient = persistPatient("09120000010");
        patient.setNationalCode("1234567890");
        patientRepository.save(patient);

        assertThat(search("رضایی")).extracting(Patient::getId).contains(patient.getId());
        assertThat(search("علی رضایی")).extracting(Patient::getId).contains(patient.getId());
        assertThat(search("09120000010")).extracting(Patient::getId).contains(patient.getId());
        // Persian digits are normalized before matching stored numbers.
        assertThat(search("۰۹۱۲-۰۰۰۰-۰۱۰".replace("-", "")))
                .extracting(Patient::getId).contains(patient.getId());
        assertThat(search("1234567890")).extracting(Patient::getId).contains(patient.getId());
        assertThat(search("REC-09120000010")).extracting(Patient::getId).contains(patient.getId());
        assertThat(search("rec-09120000010")).extracting(Patient::getId).contains(patient.getId());
        // Record number typed with Persian digits.
        assertThat(search("REC-۰۹۱۲۰۰۰۰۰۱۰")).extracting(Patient::getId).contains(patient.getId());
        // Bare numeric part of the record number.
        assertThat(search("09120000010")).extracting(Patient::getId).contains(patient.getId());
        assertThat(search("no-such-thing")).isEmpty();
    }

    @Test
    void searchNeverReturnsSoftDeletedPatients() {

        Patient patient = persistPatient("09120000011");

        assertThat(search("رضایی")).isNotEmpty();

        patient.setIsDeleted(true);
        patientRepository.save(patient);

        assertThat(search("رضایی")).isEmpty();
        assertThat(search("09120000011")).isEmpty();
    }

    private java.util.List<Patient> search(String keyword) {
        return patientRepository.findAll(
                ir.dentaldesk.util.PatientSpecification.isNotDeleted()
                        .and(ir.dentaldesk.util.PatientSpecification.search(keyword)));
    }

    private static Path createTestRoot() {
        try {
            return Files.createTempDirectory("dentaldesk-jpa");
        } catch (IOException ex) {
            throw new IllegalStateException("Could not create test directory", ex);
        }
    }
}
