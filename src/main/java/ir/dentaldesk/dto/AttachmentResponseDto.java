package ir.dentaldesk.dto;

import ir.dentaldesk.model.enumeration.FileType;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import lombok.*;

import java.time.LocalDateTime;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AttachmentResponseDto {

    private Long id;

    private String title;

    private String fileName;

    private Long fileSize;

    private FileType fileType;

    /**
     * Explicit before/after classification of the image.
     */
    private ToothImageStage stage;

    /**
     * The tooth-treatment entry this image belongs to.
     */
    private Long toothId;

    /**
     * Convenience: the session the owning tooth belongs to.
     */
    private Long sessionId;

    private LocalDateTime uploadedAt;
}
