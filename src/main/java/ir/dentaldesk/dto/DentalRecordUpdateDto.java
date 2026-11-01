package ir.dentaldesk.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.*;

import java.time.LocalDate;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class DentalRecordUpdateDto {


    @NotNull(message = "{dental.record.id.required}")
    private Long dentalRecordId;


    private String recordNumber;


    private Boolean hasDrugAllergy;

    @Size(
            max = 1000,
            message = "{dental.record.description.size}"
    )
    private String drugAllergyDescription;


    private Boolean hasFoodAllergy;

    @Size(
            max = 1000,
            message = "{dental.record.description.size}"
    )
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


    @Size(
            max = 2000,
            message = "{dental.record.special.disease.size}"
    )
    private String specialDisease;


    @Size(
            max = 2000,
            message = "{dental.record.medical.notes.size}"
    )
    private String medicalNotes;


    @Size(
            max = 2000,
            message = "{dental.record.chief.complaint.size}"
    )
    private String chiefComplaint;


    private Boolean orthodonticHistory;

    private Boolean implantHistory;

    private Boolean prosthesisHistory;

    private Boolean scalingHistory;

    private Boolean rootCanalHistory;

    private Boolean gumSurgeryHistory;

    private Boolean jawJointProblem;

    private Boolean teethGrinding;


    @Size(
            max = 2000,
            message = "{dental.record.other.history.size}"
    )
    private String otherDentalHistory;


    @Size(
            max = 5000,
            message = "{dental.record.consent.text.size}"
    )
    private String consentText;


    @Size(
            max = 1000,
            message = "{dental.record.medication.size}"
    )
    private String currentMedication;


    private LocalDate consentDate;


    private String patientSignaturePath;


    private String pdfPath;

}