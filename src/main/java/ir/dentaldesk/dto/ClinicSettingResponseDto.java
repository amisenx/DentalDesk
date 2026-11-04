package ir.dentaldesk.dto;

import lombok.*;

import java.time.LocalDateTime;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ClinicSettingResponseDto {

    private Long id;

    private String clinicName;

    private String dentistName;

    private String specialty;

    private String medicalCouncilNumber;

    private String phoneNumber;

    private String mobileNumber;

    private String address;

    private String logoPath;

    private String stampPath;

    private String signaturePath;

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;
}
