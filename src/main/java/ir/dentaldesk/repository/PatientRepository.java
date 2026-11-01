package ir.dentaldesk.repository;

import ir.dentaldesk.model.Patient;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

import java.time.LocalDateTime;

@Repository
public interface PatientRepository extends JpaRepository<Patient, Long>, JpaSpecificationExecutor<Patient> {
    Optional<Patient> findByIdAndIsDeletedFalse(Long id);

    boolean existsByIdAndIsDeletedFalse(Long id);

    List<Patient> findAllByIsDeletedFalse();

    boolean existsByMobileNumberAndIsDeletedFalse(String mobileNumber);

    boolean existsByNationalCodeAndIsDeletedFalse(String nationalCode);

    boolean existsByMobileNumberAndIdNotAndIsDeletedFalse(
            String mobileNumber,
            Long id
    );

    boolean existsByNationalCodeAndIdNotAndIsDeletedFalse(
            String nationalCode,
            Long id
    );

    long countByIsDeletedFalse();

    long countByIsDeletedFalseAndCreatedAtBetween(
            LocalDateTime start,
            LocalDateTime end
    );

    @EntityGraph(attributePaths = {
            "dentalRecord"
    })
    Optional<Patient> findByDentalRecord_RecordNumberAndIsDeletedFalse(
            String recordNumber
    );

    @Override
    @EntityGraph(attributePaths = {
            "dentalRecord"
    })
    Page<Patient> findAll(Specification<Patient> spec, Pageable pageable);

}
