package ir.dentaldesk.dto;

import ir.dentaldesk.model.enumeration.Gender;
import lombok.*;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PatientResponseDto {

    private Long id;

    private String firstName;

    private String lastName;

    private String fullName;

    private String mobileNumber;

    private String emergencyContactName;

    private String emergencyContactPhone;

    private Boolean isMarried;

    private String nationalCode;

    private LocalDate birthDate;

    private Gender gender;

    private String occupation;

    private String address;

    private String description;

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;

    private DentalRecordResponseDto dentalRecord;

}