package ir.dentaldesk.model;

import ir.dentaldesk.model.enumeration.FileType;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * A before/after image of one treated tooth inside one treatment
 * session.
 * <p>
 * Attachments are used exclusively for tooth images: every row belongs
 * to exactly one {@link TreatmentSessionTooth} and is explicitly
 * classified as a {@link ToothImageStage#BEFORE} or
 * {@link ToothImageStage#AFTER} picture. General documents can no
 * longer be attached to patients, records or sessions.
 */
@Entity
@Table(
        name = "TBL_ATTACHMENT",
        indexes = {
                @Index(name = "idx_attachment_tooth", columnList = "treatment_session_tooth_id")
        }
)
@Getter
@Setter
public class Attachment {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /**
     * Image title / short description (defaults to the original
     * filename when none is provided).
     */
    @Column(nullable = false, length = 100)
    private String title;

    /** Original display name as sent by the client (sanitized). */
    @Column(nullable = false)
    private String fileName;

    /** Storage key inside the attachment directory — never a client path. */
    @Column(nullable = false)
    private String filePath;

    private Long fileSize;

    @Enumerated(EnumType.STRING)
    private FileType fileType;

    /**
     * The tooth-treatment entry this image belongs to (required).
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "treatment_session_tooth_id", nullable = false)
    private TreatmentSessionTooth treatmentSessionTooth;

    /** Explicit before/after classification (required). */
    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private ToothImageStage stage;

    private LocalDateTime uploadedAt;

    @PrePersist
    public void prePersist() {
        uploadedAt = LocalDateTime.now();
    }
}
