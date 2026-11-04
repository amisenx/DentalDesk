package ir.dentaldesk.dto;

import jakarta.validation.constraints.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TreatmentSessionCreateDto {

    @NotNull(message = "{treatment.session.patient.required}")
    private Long patientId;

    @Positive(message = "{treatment.session.number.invalid}")
    private Integer sessionNumber;

    @NotNull(message = "{treatment.session.date.required}")
    private LocalDateTime treatmentDate;

    @Size(max = 2000, message = "{treatment.session.complaint.size}")
    private String chiefComplaint;

    @Size(max = 2000, message = "{treatment.session.description.size}")
    private String treatmentDescription;

    @Size(max = 2000, message = "{treatment.session.notes.size}")
    private String doctorNotes;

    /**
     * Optional on purpose: a <b>reservation</b> only books date and
     * time. The cost is recorded later, when the patient actually
     * visits and is treated (null becomes zero).
     */
    @DecimalMin(value = "0", message = "{treatment.session.cost.negative}")
    private BigDecimal sessionCost;

    @DecimalMin(value = "0", message = "{treatment.session.paid.negative}")
    private BigDecimal paidAmount;
}
