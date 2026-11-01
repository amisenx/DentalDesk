package ir.dentaldesk.dto;

import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDate;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class DentalRecordResponseDto {

    private Long id;

    private String recordNumber;

    private Boolean hasDrugAllergy;
    private String drugAllergyDescription;

    private Boolean hasFoodAllergy;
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

    private String specialDisease;
    private String medicalNotes;

    private String chiefComplaint;

    private Boolean orthodonticHistory;
    private Boolean implantHistory;
    private Boolean prosthesisHistory;
    private Boolean scalingHistory;
    private Boolean rootCanalHistory;
    private Boolean gumSurgeryHistory;
    private Boolean jawJointProblem;
    private Boolean teethGrinding;

    private String otherDentalHistory;

    private String consentText;

    private String currentMedication;

    private LocalDate consentDate;

    private String patientSignaturePath;

    private String pdfPath;

    private BigDecimal totalCost;

    private BigDecimal totalPaid;

    private BigDecimal totalDebt;

}