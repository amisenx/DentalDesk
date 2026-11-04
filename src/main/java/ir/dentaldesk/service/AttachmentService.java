package ir.dentaldesk.service;

import ir.dentaldesk.dto.AttachmentResponseDto;
import ir.dentaldesk.dto.AttachmentUploadDto;
import ir.dentaldesk.dto.ToothImagesResponseDto;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

public interface AttachmentService {

    /**
     * Validates and stores one before/after image of a treated tooth.
     * The tooth must belong to the given session; the actual image
     * content is sniffed and decoded — client-declared names and types
     * are never trusted.
     */
    AttachmentResponseDto uploadToothImage(
            Long sessionId,
            Long toothId,
            ToothImageStage stage,
            MultipartFile file,
            AttachmentUploadDto dto
    );

    /**
     * All images of one tooth-treatment entry, grouped by stage.
     */
    ToothImagesResponseDto findToothImages(Long sessionId, Long toothId);

    /**
     * Every tooth image of one patient (through
     * tooth → session → record), newest first.
     */
    List<AttachmentResponseDto> findByPatient(Long patientId);

    AttachmentResponseDto findById(Long attachmentId);

    /**
     * Stored file content of an attachment, used by the download endpoint.
     */
    byte[] loadFile(Long attachmentId);

    /**
     * Removes one image together with its physical file.
     */
    void delete(Long attachmentId);
}
