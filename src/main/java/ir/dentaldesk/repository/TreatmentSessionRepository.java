package ir.dentaldesk.repository;

import ir.dentaldesk.model.TreatmentSession;
import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface TreatmentSessionRepository extends JpaRepository<TreatmentSession, Long> {

    /**
     * Sessions of one record together with their treated teeth and the
     * teeth's images, so response mapping needs no extra queries.
     */
    @EntityGraph(attributePaths = {
            "teeth",
            "teeth.attachments",
            "dentalRecord",
            "dentalRecord.patient"
    })
    List<TreatmentSession> findByDentalRecordIdAndIsDeletedFalseOrderBySessionNumberAsc(Long dentalRecordId);

    @EntityGraph(attributePaths = {
            "teeth",
            "teeth.attachments",
            "dentalRecord",
            "dentalRecord.patient"
    })
    List<TreatmentSession> findByDentalRecordPatientIdAndIsDeletedFalseOrderByTreatmentDateDesc(Long patientId);

    /**
     * Single-session lookup with the full tooth/image graph loaded.
     */
    @Override
    @EntityGraph(attributePaths = {
            "teeth",
            "teeth.attachments",
            "dentalRecord",
            "dentalRecord.patient"
    })
    Optional<TreatmentSession> findById(Long id);

    /**
     * Same lookup, but soft-deleted sessions are invisible here — used
     * whenever the session is returned to a client or rendered into a
     * report.
     */
    @EntityGraph(attributePaths = {
            "teeth",
            "teeth.attachments",
            "dentalRecord",
            "dentalRecord.patient"
    })
    Optional<TreatmentSession> findByIdAndIsDeletedFalse(Long id);

    boolean existsByIdAndDentalRecordId(Long id, Long dentalRecordId);

    /**
     * Highest session number used inside one dental record; used to
     * generate the next sequential session number.
     */
    @Query("select coalesce(max(s.sessionNumber), 0) from TreatmentSession s where s.dentalRecord.id = :dentalRecordId")
    Integer findMaxSessionNumber(@Param("dentalRecordId") Long dentalRecordId);

    /**
     * Total amount paid during the given date range (dashboard income).
     * Soft-deleted sessions and sessions of soft-deleted records or
     * patients never count as income.
     */
    @Query("""
            select coalesce(sum(s.paidAmount), 0) from TreatmentSession s
                join s.dentalRecord r
                join r.patient p
            where s.treatmentDate between :start and :end
              and coalesce(s.isDeleted, false) = false
              and coalesce(r.isDeleted, false) = false
              and coalesce(p.isDeleted, false) = false
            """)
    BigDecimal sumPaidAmountBetween(@Param("start") LocalDateTime start, @Param("end") LocalDateTime end);

    /**
     * Cross-patient session search: every criterion is optional and
     * combined with AND. {@code recordNumber} matches exactly;
     * {@code patientName} matches as a case-insensitive substring on
     * first or last name. Soft-deleted sessions and sessions of
     * soft-deleted patients/records are never returned.
     */
    @Query("""
            select s from TreatmentSession s
                join fetch s.dentalRecord r
                join fetch r.patient p
            where (:from is null or s.treatmentDate >= :from)
              and (:to is null or s.treatmentDate <= :to)
              and (:recordNumber is null or lower(r.recordNumber) = lower(:recordNumber))
              and (:patientName is null
                   or lower(p.firstName) like concat('%', lower(:patientName), '%')
                   or lower(p.lastName) like concat('%', lower(:patientName), '%'))
              and (:status is null or s.status = :status)
              and coalesce(s.isDeleted, false) = false
              and coalesce(r.isDeleted, false) = false
              and coalesce(p.isDeleted, false) = false
            order by s.treatmentDate desc
            """)
    List<TreatmentSession> search(
            @Param("from") LocalDateTime from,
            @Param("to") LocalDateTime to,
            @Param("recordNumber") String recordNumber,
            @Param("patientName") String patientName,
            @Param("status") TreatmentSessionStatus status);

    /**
     * Sessions whose reserved time is already over and which are still
     * marked SCHEDULED — the candidates the automatic no-show sweep
     * flips to NO_SHOW. Soft-deleted sessions are never swept.
     */
    @Query("""
            select s from TreatmentSession s
            where s.status = :status
              and s.treatmentDate < :time
              and coalesce(s.isDeleted, false) = false
            """)
    List<TreatmentSession> findByStatusAndTreatmentDateBefore(
            @Param("status") TreatmentSessionStatus status,
            @Param("time") LocalDateTime time);
}
