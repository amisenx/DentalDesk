package ir.dentaldesk.dto;

import jakarta.validation.Valid;
import lombok.*;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PatientUpdateDto {

    /**
     * Injected from the request path by the controller; not part of
     * the request body contract.
     */
    private Long patientId;


    @Valid
    private PatientUpdateFieldsDto patient;


    @Valid
    private DentalRecordUpdateDto dentalRecord;

}