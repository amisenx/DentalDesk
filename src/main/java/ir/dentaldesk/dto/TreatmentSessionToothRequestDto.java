package ir.dentaldesk.dto;

import ir.dentaldesk.model.enumeration.ToothQuadrant;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.*;

/**
 * One tooth treated during a session. A create/update request carries
 * one or several of these; the quadrant and the 1–8 tooth number
 * identify the tooth, the description and notes are tooth-specific.
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TreatmentSessionToothRequestDto {

    @NotNull(message = "{tooth.quadrant.required}")
    private ToothQuadrant quadrant;

    @NotNull(message = "{tooth.number.required}")
    @Min(value = 1, message = "{tooth.number.invalid}")
    @Max(value = 8, message = "{tooth.number.invalid}")
    private Integer toothNumber;

    @Size(max = 2000, message = "{tooth.description.size}")
    private String toothTreatmentDescription;

    @Size(max = 2000, message = "{tooth.notes.size}")
    private String toothNotes;
}
