package ir.dentaldesk.model;

import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

@Entity
@Table(name = "TBL_DENTAL_RECORD")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DentalRecord {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private String recordNumber;

    @OneToOne
    @JoinColumn(name = "patient_id", nullable = false)
    private Patient patient;

    private Boolean hasDrugAllergy;

    @Column(columnDefinition = "TEXT")
    private String drugAllergyDescription;

    private Boolean hasFoodAllergy;

    @Column(columnDefinition = "TEXT")
    private String foodAllergyDescription;

    private Boolean heartDisease;

    private Boolean highBloodPressure;

    private Boolean diabetes;

    private Boolean hepatitis;

    private Boolean hiv;

    private Boolean thyroidDisease;

    private Boolean bleedingDisorder;

    private Boolean kidneyDisease;

    private Boolean pregnancy;

    private Boolean smoker;

    private Boolean previousSurgery;

    @Column(columnDefinition = "TEXT")
    private String specialDisease;

    @Column(columnDefinition = "TEXT")
    private String medicalNotes;

    @Column(columnDefinition = "TEXT")
    private String chiefComplaint;

    private Boolean orthodonticHistory;

    private Boolean implantHistory;

    private Boolean prosthesisHistory;

    private Boolean scalingHistory;

    private Boolean rootCanalHistory;

    private Boolean gumSurgeryHistory;

    private Boolean jawJointProblem;

    private Boolean teethGrinding;

    @Column(columnDefinition = "TEXT")
    private String otherDentalHistory;

    @Column(columnDefinition = "TEXT")
    private String consentText;

    @Column(columnDefinition = "TEXT")
    private String currentMedication;

    private LocalDate consentDate;

    private String patientSignaturePath;

    private String pdfPath;

    @Column(nullable = false)
    private BigDecimal totalCost = BigDecimal.ZERO;

    @Column(nullable = false)
    private BigDecimal totalPaid = BigDecimal.ZERO;

    @Column(nullable = false)
    private BigDecimal totalDebt = BigDecimal.ZERO;

    @OneToMany(mappedBy = "dentalRecord",
            cascade = CascadeType.ALL,
            orphanRemoval = true)
    private List<TreatmentSession> treatmentSessions;

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;

    private Boolean isDeleted;

    @PrePersist
    public void prePersist() {
        createdAt = LocalDateTime.now();
        updatedAt = LocalDateTime.now();

        if (totalCost == null)
            totalCost = BigDecimal.ZERO;

        if (totalPaid == null)
            totalPaid = BigDecimal.ZERO;

        if (totalDebt == null)
            totalDebt = BigDecimal.ZERO;

        isDeleted = false;
    }

    @PreUpdate
    public void preUpdate() {
        updatedAt = LocalDateTime.now();
    }
}