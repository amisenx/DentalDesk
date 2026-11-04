package ir.dentaldesk.repository;

import ir.dentaldesk.model.Attachment;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface AttachmentRepository extends JpaRepository<Attachment, Long> {

    List<Attachment> findByTreatmentSessionToothIdOrderByUploadedAtDesc(Long toothId);

    List<Attachment> findByTreatmentSessionToothIdAndStageOrderByUploadedAtDesc(
            Long toothId,
            ToothImageStage stage
    );

    /**
     * Every image of one treatment session, reached through the
     * session's treated teeth — used by the session report.
     */
    @Query("""
            select image from Attachment image
            join fetch image.treatmentSessionTooth tooth
            where tooth.treatmentSession.id = :sessionId
            order by tooth.id asc, image.uploadedAt asc
            """)
    List<Attachment> findAllBySessionId(@Param("sessionId") Long sessionId);

    /**
     * Every tooth image of one patient (through tooth → session →
     * record), newest first.
     */
    @Query("""
            select image from Attachment image
            join fetch image.treatmentSessionTooth tooth
            join tooth.treatmentSession session
            join session.dentalRecord record
            where record.patient.id = :patientId
              and coalesce(session.isDeleted, false) = false
              and coalesce(record.isDeleted, false) = false
              and coalesce(record.patient.isDeleted, false) = false
            order by image.uploadedAt desc
            """)
    List<Attachment> findAllByPatientId(@Param("patientId") Long patientId);
}
