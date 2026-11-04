package ir.dentaldesk.dto;

import jakarta.validation.constraints.*;
import lombok.*;

import java.time.LocalDate;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class DentalRecordCreateDto {


    private String recordNumber;


    @NotNull(message = "{dental.record.drug.allergy.required}")
    private Boolean hasDrugAllergy;

    @Size(max = 1000, message = "{dental.record.description.size}")
    private String drugAllergyDescription;



    @NotNull(message = "{dental.record.food.allergy.required}")
    private Boolean hasFoodAllergy;

    @Size(max = 1000, message = "{dental.record.description.size}")
    private String foodAllergyDescription;



    @NotNull(message = "{dental.record.heart.disease.required}")
    private Boolean heartDisease;


    @NotNull(message = "{dental.record.high.blood.pressure.required}")
    private Boolean highBloodPressure;


    @NotNull(message = "{dental.record.diabetes.required}")
    private Boolean diabetes;


    @NotNull(message = "{dental.record.hepatitis.required}")
    private Boolean hepatitis;


    @NotNull(message = "{dental.record.hiv.required}")
    private Boolean hiv;


    @NotNull(message = "{dental.record.thyroid.disease.required}")
    private Boolean thyroidDisease;


    @NotNull(message = "{dental.record.bleeding.disorder.required}")
    private Boolean bleedingDisorder;


    @NotNull(message = "{dental.record.kidney.disease.required}")
    private Boolean kidneyDisease;


    @NotNull(message = "{dental.record.pregnancy.required}")
    private Boolean pregnancy;


    @NotNull(message = "{dental.record.smoker.required}")
    private Boolean smoker;


    @NotNull(message = "{dental.record.previous.surgery.required}")
    private Boolean previousSurgery;



    @Size(max = 2000, message = "{dental.record.special.disease.size}")
    private String specialDisease;


    @Size(max = 2000, message = "{dental.record.medical.notes.size}")
    private String medicalNotes;



    @Size(max = 2000, message = "{dental.record.chief.complaint.size}")
    private String chiefComplaint;



    @NotNull(message = "{dental.record.orthodontic.history.required}")
    private Boolean orthodonticHistory;


    @NotNull(message = "{dental.record.implant.history.required}")
    private Boolean implantHistory;


    @NotNull(message = "{dental.record.prosthesis.history.required}")
    private Boolean prosthesisHistory;


    @NotNull(message = "{dental.record.scaling.history.required}")
    private Boolean scalingHistory;


    @NotNull(message = "{dental.record.root.canal.history.required}")
    private Boolean rootCanalHistory;


    @NotNull(message = "{dental.record.gum.surgery.history.required}")
    private Boolean gumSurgeryHistory;


    @NotNull(message = "{dental.record.jaw.joint.problem.required}")
    private Boolean jawJointProblem;


    @NotNull(message = "{dental.record.teeth.grinding.required}")
    private Boolean teethGrinding;



    @Size(max = 2000, message = "{dental.record.other.history.size}")
    private String otherDentalHistory;


    @Size(max = 5000, message = "{dental.record.consent.text.size}")
    private String consentText;



    @Size(max = 1000, message = "{dental.record.medication.size}")
    private String currentMedication;



    private LocalDate consentDate;


    private String patientSignaturePath;


    private String pdfPath;

}