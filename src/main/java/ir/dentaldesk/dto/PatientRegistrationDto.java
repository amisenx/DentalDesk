package ir.dentaldesk.dto;

import jakarta.validation.Valid;
import lombok.*;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PatientRegistrationDto {
    @Valid
    private PatientCreateDto patient;
    @Valid
    private DentalRecordCreateDto dentalRecord;

}