package ir.dentaldesk.dto;

import lombok.*;

import java.util.List;

/**
 * All images of one tooth-treatment entry, grouped by stage.
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ToothImagesResponseDto {

    private Long toothId;

    private List<AttachmentResponseDto> beforeImages;

    private List<AttachmentResponseDto> afterImages;
}
