package ir.dentaldesk.dto;

import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TreatmentSessionResponseDto {

    private Long id;

    private Long patientId;

    private String patientFullName;

    private String recordNumber;

    private Long dentalRecordId;

    private Integer sessionNumber;

    private LocalDateTime treatmentDate;

    /**
     * Workflow state: fresh reservations are SCHEDULED; the visit
     * later records COMPLETED / CANCELLED / NO_SHOW with the cost.
     */
    private TreatmentSessionStatus status;

    private String chiefComplaint;

    private String treatmentDescription;

    private String doctorNotes;

    /**
     * Teeth treated during this session, each with its before/after
     * images grouped by stage.
     */
    private List<TreatmentSessionToothResponseDto> teeth;

    private BigDecimal sessionCost;

    private BigDecimal paidAmount;

    private BigDecimal remainingAmount;

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;
}
