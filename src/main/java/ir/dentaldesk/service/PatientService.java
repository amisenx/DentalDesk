package ir.dentaldesk.service;

import ir.dentaldesk.dto.DebtorListDto;
import ir.dentaldesk.dto.PatientRegistrationDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.PatientUpdateDto;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

public interface PatientService {

    PatientResponseDto save(PatientRegistrationDto dto);

    PatientResponseDto update(PatientUpdateDto dto);

    void delete(Long patientId);

    PatientResponseDto findById(Long patientId);

    Page<PatientResponseDto> findAll(Pageable pageable);

    Page<PatientResponseDto> search(String keyword, String field, Pageable pageable);

    boolean exists(Long patientId);

    PatientResponseDto findByRecordNumber(String recordNumber);

    /**
     * Patients with an outstanding balance, largest debt first, plus
     * the grand total — the data source of the «debtors only» patient
     * filter.
     */
    DebtorListDto findDebtors();
}
