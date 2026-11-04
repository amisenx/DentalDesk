package ir.dentaldesk.controller;

import ir.dentaldesk.dto.AttachmentResponseDto;
import ir.dentaldesk.dto.AttachmentUploadDto;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import ir.dentaldesk.service.AttachmentService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.nio.charset.StandardCharsets;
import java.util.List;

/**
 * Before/after images of treated teeth. Every image belongs to one
 * tooth-treatment entry of one session and is explicitly classified
 * as BEFORE or AFTER; uploads validate the real image content.
 */
@RestController
@RequiredArgsConstructor
public class AttachmentController {

    private static final String TOOTH_IMAGES_PATH =
            "/api/treatment-sessions/{sessionId}/teeth/{toothId}/images";

    private final AttachmentService attachmentService;

    /**
     * Uploads one before/after image of the tooth.
     */
    @PostMapping(value = TOOTH_IMAGES_PATH, consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<AttachmentResponseDto> upload(
            @PathVariable Long sessionId,
            @PathVariable Long toothId,
            @RequestParam ToothImageStage stage,
            @RequestParam("file") MultipartFile file,
            @Valid @ModelAttribute AttachmentUploadDto uploadDto) {

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(attachmentService.uploadToothImage(
                        sessionId, toothId, stage, file, uploadDto));
    }

    /**
     * Every tooth image of one patient, newest first.
     */
    @GetMapping("/api/attachments/patient/{patientId}")
    public ResponseEntity<List<AttachmentResponseDto>> findByPatient(
            @PathVariable Long patientId) {

        return ResponseEntity.ok(
                attachmentService.findByPatient(patientId)
        );
    }

    @GetMapping("/api/attachments/{id}")
    public ResponseEntity<AttachmentResponseDto> findById(
            @PathVariable Long id) {

        return ResponseEntity.ok(
                attachmentService.findById(id)
        );
    }

    @GetMapping("/api/attachments/{id}/download")
    public ResponseEntity<byte[]> download(@PathVariable Long id) {

        AttachmentResponseDto attachment = attachmentService.findById(id);
        byte[] content = attachmentService.loadFile(id);

        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION,
                        ContentDisposition.attachment()
                                .filename(attachment.getFileName(), StandardCharsets.UTF_8)
                                .build()
                                .toString())
                .contentType(resolveMediaType(attachment))
                .body(content);
    }

    @DeleteMapping("/api/attachments/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {

        attachmentService.delete(id);

        return ResponseEntity
                .noContent()
                .build();
    }

    private MediaType resolveMediaType(AttachmentResponseDto attachment) {

        if (attachment.getFileName() == null) {
            return MediaType.APPLICATION_OCTET_STREAM;
        }

        return attachment.getFileName().toLowerCase().endsWith(".png")
                ? MediaType.IMAGE_PNG
                : MediaType.IMAGE_JPEG;
    }
}
