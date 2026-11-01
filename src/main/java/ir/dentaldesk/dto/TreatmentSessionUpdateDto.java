package ir.dentaldesk.dto;

import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TreatmentSessionUpdateDto {

    @Positive(message = "{treatment.session.number.invalid}")
    private Integer sessionNumber;

    private LocalDateTime treatmentDate;

    /**
     * The visit outcome — set when the patient arrives. Null keeps
     * the current state (partial updates ignore nulls as everywhere).
     */
    private TreatmentSessionStatus status;

    @Size(max = 2000, message = "{treatment.session.complaint.size}")
    private String chiefComplaint;

    @Size(max = 2000, message = "{treatment.session.description.size}")
    private String treatmentDescription;

    @Size(max = 2000, message = "{treatment.session.notes.size}")
    private String doctorNotes;

    @DecimalMin(value = "0", message = "{treatment.session.cost.negative}")
    private BigDecimal sessionCost;

    @DecimalMin(value = "0", message = "{treatment.session.paid.negative}")
    private BigDecimal paidAmount;
}
