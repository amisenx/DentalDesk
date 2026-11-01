package ir.dentaldesk.dto;

import ir.dentaldesk.model.enumeration.ToothQuadrant;
import lombok.*;

import java.time.LocalDateTime;
import java.util.List;

/**
 * A treated tooth with its before/after images grouped by stage.
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TreatmentSessionToothResponseDto {

    private Long id;

    private ToothQuadrant quadrant;

    private Integer toothNumber;

    private String toothTreatmentDescription;

    private String toothNotes;

    private List<AttachmentResponseDto> beforeImages;

    private List<AttachmentResponseDto> afterImages;

    /**
     * Session context — filled when the tooth is returned standalone
     * (e.g. treatment history); redundant inside a session payload.
     */
    private Long sessionId;

    private Integer sessionNumber;

    private LocalDateTime sessionDate;

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;
}
