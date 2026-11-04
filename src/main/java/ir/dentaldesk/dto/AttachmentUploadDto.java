package ir.dentaldesk.dto;

import jakarta.validation.constraints.Size;
import lombok.*;

/**
 * Metadata sent together with the multipart image on upload. The
 * tooth-treatment entry (session + tooth path variables) and the
 * {@code stage} request parameter identify the owner and the
 * before/after classification; only the optional description lives
 * here. The stage is validated in the controller/service, not by
 * bean validation, so that a clear localized error is returned.
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AttachmentUploadDto {

    /**
     * Optional image description/title. When omitted the original
     * filename is used.
     */
    @Size(max = 100, message = "{attachment.title.size}")
    private String title;
}
