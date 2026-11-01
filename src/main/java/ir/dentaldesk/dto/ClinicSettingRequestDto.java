package ir.dentaldesk.dto;

import jakarta.validation.constraints.Size;
import lombok.*;

/**
 * Payload for creating or updating the (single) clinic settings row.
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ClinicSettingRequestDto {

    @Size(max = 100, message = "{clinic.setting.name.size}")
    private String clinicName;

    @Size(max = 100, message = "{clinic.setting.dentist.size}")
    private String dentistName;

    @Size(max = 100, message = "{clinic.setting.specialty.size}")
    private String specialty;

    @Size(max = 50, message = "{clinic.setting.council.size}")
    private String medicalCouncilNumber;

    @Size(max = 20, message = "{clinic.setting.phone.size}")
    private String phoneNumber;

    @Size(max = 20, message = "{clinic.setting.mobile.size}")
    private String mobileNumber;

    @Size(max = 2000, message = "{clinic.setting.address.size}")
    private String address;

    @Size(max = 500, message = "{clinic.setting.path.size}")
    private String logoPath;

    @Size(max = 500, message = "{clinic.setting.path.size}")
    private String stampPath;

    @Size(max = 500, message = "{clinic.setting.path.size}")
    private String signaturePath;
}
