package ir.dentaldesk.repository;

import ir.dentaldesk.model.DentalRecord;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

@Repository
public interface DentalRecordRepository extends JpaRepository<DentalRecord, Long> {

    Optional<DentalRecord> findByRecordNumber(String recordNumber);

    boolean existsByRecordNumber(String recordNumber);

    Optional<DentalRecord> findByPatientId(Long patientId);

    List<DentalRecord> findByTotalDebtGreaterThanOrderByTotalDebtDesc(BigDecimal totalDebt);

    /**
     * Highest used record id; used to generate a unique sequential record number.
     */
    @Query("select coalesce(max(d.id), 0) from DentalRecord d")
    Long findMaxId();

    /**
     * Sum of all outstanding debts across dental records.
     */
    @Query("select coalesce(sum(d.totalDebt), 0) from DentalRecord d")
    BigDecimal sumTotalDebt();
}
