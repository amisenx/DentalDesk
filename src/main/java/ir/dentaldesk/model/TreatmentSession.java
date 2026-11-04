package ir.dentaldesk.model;

import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Set;

@Entity
@Table(name = "TBL_TREATMENT_SESSION")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TreatmentSession {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Integer sessionNumber;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "dental_record_id", nullable = false)
    private DentalRecord dentalRecord;

    @Column(nullable = false)
    private LocalDateTime treatmentDate;

    @Column(columnDefinition = "TEXT")
    private String chiefComplaint;

    @Column(columnDefinition = "TEXT")
    private String treatmentDescription;

    /**
     * Legacy free-text field kept as a read-only archive of the old
     * "treated teeth" notes. New tooth data lives in the normalized
     * {@link TreatmentSessionTooth} entries; nothing writes this column
     * anymore.
     */
    private String treatedTeeth;

    @Column(columnDefinition = "TEXT")
    private String doctorNotes;

    /**
     * Workflow state of the session. A reservation starts
     * {@link ir.dentaldesk.model.enumeration.TreatmentSessionStatus#SCHEDULED}
     * without any cost; the visit later records the outcome
     * (COMPLETED / CANCELLED / NO_SHOW) together with cost and
     * treatment details.
     *
     * <p>Nullable on purpose: sessions recorded before this column
     * existed carry NULL until the startup backfill in
     * {@code LegacyDataMigrator} assigns them a state — SQLite
     * cannot add a NOT NULL column to an existing table, so the
     * column itself must stay nullable. New rows always get a value
     * through {@link #prePersist}.</p>
     */
    @Enumerated(EnumType.STRING)
    @Column(length = 20)
    private TreatmentSessionStatus status;

    @Column(nullable = false)
    private BigDecimal sessionCost = BigDecimal.ZERO;

    @Column(nullable = false)
    private BigDecimal paidAmount = BigDecimal.ZERO;

    @Column(nullable = false)
    private BigDecimal remainingAmount = BigDecimal.ZERO;

    /**
     * Soft-delete flag: deleting a session only marks it, the row (and
     * its teeth/images) stay in the database for potential recovery.
     * Nullable on purpose — SQLite cannot add a NOT NULL column to an
     * existing table, so the startup backfill in
     * {@code LegacyDataMigrator} assigns FALSE to legacy rows.
     */
    private Boolean isDeleted;


    /**
     * The teeth treated during this session, each with its own
     * description, notes and before/after images. Deleting a session
     * removes its teeth and their image metadata (physical files are
     * cleaned up by the service layer); session-level clinical and
     * financial fields are unaffected by tooth changes.
     * <p>
     * A {@link Set} (not a List): Hibernate cannot fetch two List bags
     * in one entity graph (MultipleBagFetchException), and sessions
     * are always loaded together with their teeth and images.
     */
    @OneToMany(mappedBy = "treatmentSession", cascade = CascadeType.ALL, orphanRemoval = true)
    @OrderBy("id ASC")
    private Set<TreatmentSessionTooth> teeth;

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;

    @PrePersist
    public void prePersist() {

        createdAt = LocalDateTime.now();
        updatedAt = LocalDateTime.now();
        isDeleted = false;

        if (status == null) {
            status = TreatmentSessionStatus.SCHEDULED;
        }

        if (sessionCost == null)
            sessionCost = BigDecimal.ZERO;

        if (paidAmount == null)
            paidAmount = BigDecimal.ZERO;

        if (remainingAmount == null)
            remainingAmount = BigDecimal.ZERO;

        calculateRemainingAmount();
    }

    @PreUpdate
    public void preUpdate() {

        updatedAt = LocalDateTime.now();

        calculateRemainingAmount();
    }

    private void calculateRemainingAmount() {
        remainingAmount = sessionCost.subtract(paidAmount);

        if (remainingAmount.compareTo(BigDecimal.ZERO) < 0) {
            remainingAmount = BigDecimal.ZERO;
        }
    }
}