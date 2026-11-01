package ir.dentaldesk.service.impl;

import ir.dentaldesk.dto.DebtorListDto;
import ir.dentaldesk.dto.PatientRegistrationDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.PatientUpdateDto;
import ir.dentaldesk.dto.mapper.DentalRecordMapper;
import ir.dentaldesk.dto.mapper.PatientMapper;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.DentalRecord;
import ir.dentaldesk.model.Patient;
import ir.dentaldesk.repository.DentalRecordRepository;
import ir.dentaldesk.repository.PatientRepository;
import ir.dentaldesk.service.PatientService;
import ir.dentaldesk.util.PatientSpecification;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.transaction.annotation.Transactional;
import ir.dentaldesk.util.PersianDigits;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.data.jpa.domain.Specification;

import java.math.BigDecimal;
import java.util.List;


@Service
@RequiredArgsConstructor
public class PatientServiceImpl implements PatientService {
    private final PatientRepository patientRepository;
    private final DentalRecordRepository dentalRecordRepository;
    private final DentalRecordMapper dentalRecordMapper;
    private final PatientMapper patientMapper;

    @Override
    @Transactional
    public PatientResponseDto save(PatientRegistrationDto dto) {

        if (patientRepository.existsByMobileNumberAndIsDeletedFalse(
                dto.getPatient().getMobileNumber())) {

            throw new BusinessException("patient.mobile.exists");
        }

        String nationalCode = dto.getPatient().getNationalCode();

        if (nationalCode != null &&
                patientRepository.existsByNationalCodeAndIsDeletedFalse(nationalCode)) {

            throw new BusinessException("patient.national.code.exists");
        }

        Patient patient = patientMapper.toEntity(dto.getPatient());

        DentalRecord dentalRecord =
                dentalRecordMapper.toEntity(dto.getDentalRecord());

        dentalRecord.setRecordNumber(resolveRecordNumber(
                dto.getDentalRecord().getRecordNumber()));

        patient.setDentalRecord(dentalRecord);
        dentalRecord.setPatient(patient);

        Patient savedPatient;
        try {
            savedPatient = patientRepository.save(patient);
        } catch (DataIntegrityViolationException ex) {
            // Two concurrent registrations asked for the same record
            // number: the unique constraint caught the race — surface a
            // meaningful error instead of an internal one.
            throw new BusinessException("dental.record.number.exists");
        }

        return patientMapper.toResponseDto(savedPatient);
    }

    /**
     * Uses the given record number (after format and uniqueness checks)
     * or generates a sequential one derived from the highest record
     * id. A requested custom number is never silently replaced — it
     * only receives the standard {@code REC-} prefix so every record
     * number is displayed in the same format.
     */
    private String resolveRecordNumber(String requestedRecordNumber) {

        if (requestedRecordNumber == null || requestedRecordNumber.isBlank()) {
            return "REC-" + String.format(
                    "%06d",
                    dentalRecordRepository.findMaxId() + 1
            );
        }

        // Record numbers are stored with plain English digits even
        // when the user typed Persian ones.
        String custom = PersianDigits
                .toEnglish(requestedRecordNumber)
                .trim();

        // The same format and uniqueness rules as before apply to the
        // entered number itself…
        if (custom.length() < 3 || custom.length() > 50) {
            throw new BusinessException("dental.record.number.invalid");
        }

        // …while uniqueness is checked on the final stored value, so a
        // manual entry can never collide with an existing REC- number.
        if (dentalRecordRepository.existsByRecordNumber(withRecordPrefix(custom))) {
            throw new BusinessException("dental.record.number.exists");
        }

        // A manually entered number carries the same REC- prefix as
        // the automatically generated ones.
        return withRecordPrefix(custom);
    }

    /**
     * Ensures a manually entered record number carries the standard
     * {@code REC-} prefix in its canonical uppercase form, so it is
     * displayed exactly like an automatically generated one.
     */
    private static String withRecordPrefix(String recordNumber) {
        if (recordNumber.regionMatches(true, 0, "REC-", 0, 4)) {
            return "REC-" + recordNumber.substring(4);
        }
        return "REC-" + recordNumber;
    }

    @Override
    @Transactional
    public PatientResponseDto update(PatientUpdateDto dto) {

        Patient patient = patientRepository
                .findByIdAndIsDeletedFalse(dto.getPatientId())
                .orElseThrow(() ->
                        new BusinessException("patient.not.found"));

        String mobile = dto.getPatient().getMobileNumber();

        if (mobile != null &&
                patientRepository.existsByMobileNumberAndIdNotAndIsDeletedFalse(
                        mobile,
                        patient.getId())) {

            throw new BusinessException("patient.mobile.exists");
        }

        String nationalCode = dto.getPatient().getNationalCode();

        if (nationalCode != null &&
                patientRepository.existsByNationalCodeAndIdNotAndIsDeletedFalse(
                        nationalCode,
                        patient.getId())) {

            throw new BusinessException("patient.national.code.exists");
        }

        // The record number is permanent: an unrelated update (even one
        // carrying a different number) never changes or regenerates it.
        String permanentRecordNumber = patient.getDentalRecord().getRecordNumber();

        patientMapper.updateEntity(
                dto.getPatient(),
                patient
        );

        dentalRecordMapper.updateEntity(
                dto.getDentalRecord(),
                patient.getDentalRecord()
        );

        patient.getDentalRecord().setRecordNumber(permanentRecordNumber);

        Patient updatedPatient = patientRepository.save(patient);

        return patientMapper.toResponseDto(updatedPatient);
    }

    @Override
    @Transactional
    public void delete(Long patientId) {

        Patient patient = patientRepository
                .findByIdAndIsDeletedFalse(patientId)
                .orElseThrow(() ->
                        new BusinessException("patient.not.found"));

        patient.setIsDeleted(true);

        if (patient.getDentalRecord() != null) {
            patient.getDentalRecord().setIsDeleted(true);
        }

        patientRepository.save(patient);
    }

    @Override
    @Transactional(readOnly = true)
    public PatientResponseDto findById(Long patientId) {

        Patient patient = patientRepository
                .findByIdAndIsDeletedFalse(patientId)
                .orElseThrow(() ->
                        new BusinessException("patient.not.found"));

        return patientMapper.toResponseDto(patient);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<PatientResponseDto> findAll(Pageable pageable) {

        Specification<Patient> specification =
                PatientSpecification.isNotDeleted();


        return patientRepository
                .findAll(specification, pageable)
                .map(patientMapper::toResponseDto);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<PatientResponseDto> search(
            String keyword,
            String field,
            Pageable pageable
    ) {

        Specification<Patient> specification =
                PatientSpecification
                        .isNotDeleted()
                        .and(
                                PatientSpecification.searchBy(keyword, field)
                        );


        return patientRepository
                .findAll(specification, pageable)
                .map(patientMapper::toResponseDto);
    }


    @Override
    @Transactional(readOnly = true)
    public boolean exists(Long patientId) {
        return patientRepository
                .findByIdAndIsDeletedFalse(patientId)
                .isPresent();
    }

    @Override
    @Transactional(readOnly = true)
    public PatientResponseDto findByRecordNumber(
            String recordNumber
    ) {

        Patient patient =
                patientRepository
                        .findByDentalRecord_RecordNumberAndIsDeletedFalse(recordNumber)
                        .orElseThrow(
                                () -> new BusinessException("patient.record.number.not.found")
                        );


        return patientMapper.toResponseDto(patient);
    }

    @Override
    @Transactional(readOnly = true)
    public DebtorListDto findDebtors() {

        List<DentalRecord> records = dentalRecordRepository
                .findByTotalDebtGreaterThanOrderByTotalDebtDesc(BigDecimal.ZERO);

        List<DebtorListDto.DebtorEntry> entries = records.stream()
                .map(record -> DebtorListDto.DebtorEntry.builder()
                        .patientId(record.getPatient().getId())
                        .patientFullName(record.getPatient().getFullName())
                        .recordNumber(record.getRecordNumber())
                        .totalCost(record.getTotalCost())
                        .totalPaid(record.getTotalPaid())
                        .totalDebt(record.getTotalDebt())
                        .build())
                .toList();

        BigDecimal grandTotal = entries.stream()
                .map(DebtorListDto.DebtorEntry::getTotalDebt)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        return DebtorListDto.builder()
                .entries(entries)
                .grandTotalDebt(grandTotal)
                .build();
    }
}