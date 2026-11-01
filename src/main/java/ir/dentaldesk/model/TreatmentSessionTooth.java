package ir.dentaldesk.model;

import ir.dentaldesk.model.enumeration.ToothQuadrant;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;
import java.util.LinkedHashSet;
import java.util.Set;

/**
 * One treated tooth inside a treatment session.
 * <p>
 * A session can involve several teeth; each (session, quadrant,
 * tooth-number) combination appears at most once — the same tooth can
 * be treated again in other sessions. Every tooth entry carries its
 * own treatment description and optional notes, plus zero or more
 * before/after images ({@link Attachment}).
 * <p>
 * Financial data lives on the session; nothing here may influence
 * session costs or payments.
 */
@Entity
@Table(
        name = "TBL_TREATMENT_SESSION_TOOTH",
        uniqueConstraints = {
                @UniqueConstraint(
                        name = "uk_session_quadrant_tooth",
                        columnNames = {"treatment_session_id", "quadrant", "tooth_number"}
                )
        },
        indexes = {
                @Index(name = "idx_tst_quadrant_tooth", columnList = "quadrant, tooth_number")
        }
)
@Getter
@Setter
@NoArgsConstructor
public class TreatmentSessionTooth {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "treatment_session_id", nullable = false)
    private TreatmentSession treatmentSession;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private ToothQuadrant quadrant;

    /**
     * Tooth number inside its quadrant: 1 (middle of the jaw) to 8
     * (toward the back).
     */
    @Column(name = "tooth_number", nullable = false)
    private Integer toothNumber;

    @Column(columnDefinition = "TEXT")
    private String toothTreatmentDescription;

    @Column(columnDefinition = "TEXT")
    private String toothNotes;

    /**
     * Before/after images of this tooth-treatment entry. Removing an
     * image removes only its own row; the metadata cascade is local to
     * this clinical entry and never touches other records.
     * <p>
     * A {@link Set} (not a List): Hibernate cannot fetch two List bags
     * in one entity graph (MultipleBagFetchException), and session +
     * tooth images are loaded together everywhere.
     */
    @OneToMany(
            mappedBy = "treatmentSessionTooth",
            cascade = CascadeType.ALL,
            orphanRemoval = true
    )
    @OrderBy("id ASC")
    private Set<Attachment> attachments = new LinkedHashSet<>();

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;

    @PrePersist
    public void prePersist() {
        createdAt = LocalDateTime.now();
        updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    public void preUpdate() {
        updatedAt = LocalDateTime.now();
    }
}
