package ir.dentaldesk.dto;

import ir.dentaldesk.model.enumeration.Gender;
import jakarta.validation.constraints.*;
import lombok.*;

import java.time.LocalDate;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PatientUpdateFieldsDto {


    @Size(
            min = 2,
            max = 100,
            message = "{patient.first.name.size}"
    )
    private String firstName;



    @Size(
            min = 2,
            max = 100,
            message = "{patient.last.name.size}"
    )
    private String lastName;



    @Pattern(
            regexp = "^09[0-9]{9}$",
            message = "{patient.mobile.invalid}"
    )
    private String mobileNumber;



    @Size(
            max = 100,
            message = "{patient.emergency.name.size}"
    )
    private String emergencyContactName;



    @Pattern(
            regexp = "^09[0-9]{9}$",
            message = "{patient.emergency.phone.invalid}"
    )
    private String emergencyContactPhone;



    private Boolean isMarried;



    @Pattern(
            regexp = "^[0-9]{10}$",
            message = "{patient.national.code.invalid}"
    )
    private String nationalCode;



    @Past(
            message = "{patient.birth.date.invalid}"
    )
    private LocalDate birthDate;



    private Gender gender;



    @Size(
            max = 100,
            message = "{patient.occupation.size}"
    )
    private String occupation;



    @Size(
            max = 2000,
            message = "{patient.address.size}"
    )
    private String address;



    @Size(
            max = 2000,
            message = "{patient.description.size}"
    )
    private String description;

}