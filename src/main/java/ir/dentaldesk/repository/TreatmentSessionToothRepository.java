package ir.dentaldesk.repository;

import ir.dentaldesk.model.TreatmentSessionTooth;
import ir.dentaldesk.model.enumeration.ToothQuadrant;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface TreatmentSessionToothRepository extends JpaRepository<TreatmentSessionTooth, Long> {

    boolean existsByTreatmentSessionIdAndQuadrantAndToothNumber(
            Long treatmentSessionId,
            ToothQuadrant quadrant,
            Integer toothNumber
    );

    /**
     * The tooth-treatment entry behind (sessionId, toothId) — used to
     * verify that an image or update really belongs to the requested
     * session.
     */
    Optional<TreatmentSessionTooth> findByIdAndTreatmentSessionId(Long id, Long treatmentSessionId);

    @EntityGraph(attributePaths = {"treatmentSession", "treatmentSession.dentalRecord"})
    List<TreatmentSessionTooth> findByTreatmentSessionIdOrderByIdAsc(Long treatmentSessionId);

    long countByTreatmentSessionId(Long treatmentSessionId);

    /**
     * Full treatment history of one tooth of one patient: every entry
     * where this quadrant/tooth-number was treated, newest session
     * first.
     */
    @Query("""
            select tooth from TreatmentSessionTooth tooth
            join fetch tooth.treatmentSession session
            join fetch session.dentalRecord record
            join fetch record.patient patient
            where patient.id = :patientId
              and tooth.quadrant = :quadrant
              and tooth.toothNumber = :toothNumber
              and coalesce(session.isDeleted, false) = false
              and coalesce(record.isDeleted, false) = false
              and coalesce(patient.isDeleted, false) = false
            order by session.treatmentDate desc, session.id desc
            """)
    List<TreatmentSessionTooth> findToothHistory(
            @Param("patientId") Long patientId,
            @Param("quadrant") ToothQuadrant quadrant,
            @Param("toothNumber") Integer toothNumber
    );
}
