package ir.dentaldesk.service.impl;

import ir.dentaldesk.dto.AttachmentResponseDto;
import ir.dentaldesk.dto.AttachmentUploadDto;
import ir.dentaldesk.dto.ToothImagesResponseDto;
import ir.dentaldesk.dto.mapper.AttachmentMapper;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.Attachment;
import ir.dentaldesk.model.TreatmentSessionTooth;
import ir.dentaldesk.model.enumeration.FileType;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import ir.dentaldesk.repository.AttachmentRepository;
import ir.dentaldesk.repository.TreatmentSessionToothRepository;
import ir.dentaldesk.service.AttachmentService;
import ir.dentaldesk.storage.AttachmentFileStore;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

@Service
@RequiredArgsConstructor
@Slf4j
public class AttachmentServiceImpl implements AttachmentService {

    private final AttachmentRepository attachmentRepository;
    private final TreatmentSessionToothRepository toothRepository;
    private final AttachmentMapper attachmentMapper;
    private final AttachmentFileStore fileStore;

    /**
     * Effective limit for one image upload; the multipart cap above it
     * stays active as a second guard.
     */
    @Value("${dentaldesk.storage.max-image-bytes:8388608}")
    private long maxImageBytes;

    @Override
    @Transactional
    public AttachmentResponseDto uploadToothImage(
            Long sessionId,
            Long toothId,
            ToothImageStage stage,
            MultipartFile file,
            AttachmentUploadDto dto
    ) {

        if (file == null || file.isEmpty()) {
            throw new BusinessException("attachment.file.required");
        }

        if (stage == null) {
            throw new BusinessException("attachment.stage.required");
        }

        // Rejects both unknown teeth and teeth of a different session.
        TreatmentSessionTooth tooth = toothRepository
                .findByIdAndTreatmentSessionId(toothId, sessionId)
                .orElseThrow(() -> new BusinessException("tooth.not.found"));

        if (file.getSize() > maxImageBytes) {
            throw new BusinessException("attachment.file.too.large");
        }

        byte[] content;
        try {
            content = file.getBytes();
        } catch (IOException ex) {
            log.error("Could not read uploaded image", ex);
            throw new BusinessException("attachment.storage.error");
        }

        String extension = sniffAndValidateImage(content);

        String originalName = sanitizeFileName(file.getOriginalFilename());
        String title = resolveTitle(dto, originalName);

        Attachment attachment = new Attachment();
        attachment.setTitle(title);
        attachment.setFileName(originalName);
        attachment.setFileType(FileType.IMAGE);
        attachment.setStage(stage);
        attachment.setTreatmentSessionTooth(tooth);
        attachment.setFileSize((long) content.length);

        String storedKey;
        try {
            storedKey = fileStore.store(content, extension);
        } catch (IOException ex) {
            log.error("Failed to store tooth image", ex);
            throw new BusinessException("attachment.storage.error");
        }
        attachment.setFilePath(storedKey);

        // Keep both sides of the bidirectional relation in sync so the
        // tooth's in-memory image collection never misses this upload.
        if (tooth.getAttachments() != null) {
            tooth.getAttachments().add(attachment);
        }

        try {
            return attachmentMapper.toResponseDto(
                    attachmentRepository.save(attachment)
            );
        } catch (RuntimeException ex) {
            // The row could not be persisted — remove the stored file so
            // no orphan remains on disk.
            fileStore.deleteQuietly(storedKey);
            throw ex;
        }
    }

    @Override
    @Transactional(readOnly = true)
    public ToothImagesResponseDto findToothImages(Long sessionId, Long toothId) {

        toothRepository
                .findByIdAndTreatmentSessionId(toothId, sessionId)
                .orElseThrow(() -> new BusinessException("tooth.not.found"));

        List<Attachment> images = attachmentRepository
                .findByTreatmentSessionToothIdOrderByUploadedAtDesc(toothId);

        List<AttachmentResponseDto> before = new ArrayList<>();
        List<AttachmentResponseDto> after = new ArrayList<>();

        images.sort(Comparator.comparing(
                Attachment::getUploadedAt,
                Comparator.nullsLast(Comparator.naturalOrder())
        ));

        for (Attachment image : images) {
            if (image.getStage() == ToothImageStage.BEFORE) {
                before.add(attachmentMapper.toResponseDto(image));
            } else if (image.getStage() == ToothImageStage.AFTER) {
                after.add(attachmentMapper.toResponseDto(image));
            }
        }

        return ToothImagesResponseDto.builder()
                .toothId(toothId)
                .beforeImages(before)
                .afterImages(after)
                .build();
    }

    @Override
    @Transactional(readOnly = true)
    public List<AttachmentResponseDto> findByPatient(Long patientId) {

        return attachmentRepository
                .findAllByPatientId(patientId)
                .stream()
                .map(attachmentMapper::toResponseDto)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public AttachmentResponseDto findById(Long attachmentId) {
        return attachmentMapper.toResponseDto(findImage(attachmentId));
    }

    @Override
    @Transactional(readOnly = true)
    public byte[] loadFile(Long attachmentId) {

        Attachment attachment = findImage(attachmentId);

        try {
            return fileStore.read(attachment.getFilePath());
        } catch (IOException ex) {
            log.error("Could not load stored image: {}", attachment.getFilePath(), ex);
            throw new BusinessException("file.download.error");
        }
    }

    @Override
    @Transactional
    public void delete(Long attachmentId) {

        Attachment attachment = findImage(attachmentId);

        attachmentRepository.delete(attachment);

        // Removed after the metadata row; failures are logged so an
        // orphaned file can be cleaned up manually.
        fileStore.deleteQuietly(attachment.getFilePath());
    }

    /*
     * ------------------------------------------------------------------
     * Content validation
     * ------------------------------------------------------------------
     */

    /**
     * Validates the real image content, ignoring the client-declared
     * name and content type: magic bytes must match a supported format
     * (JPEG or PNG — the formats the application can actually decode)
     * and the file must fully decode as an image. Returns the storage
     * extension derived from the sniffed format, never from the
     * client-supplied name.
     */
    private String sniffAndValidateImage(byte[] content) {

        if (content == null || content.length < 12) {
            throw new BusinessException("attachment.image.invalid");
        }

        if (isJpeg(content)) {
            requireDecodable(content);
            return ".jpg";
        }

        if (isPng(content)) {
            requireDecodable(content);
            return ".png";
        }

        // Anything else — including PDFs, documents, executables,
        // WebP and renamed files — is rejected.
        throw new BusinessException("attachment.image.invalid");
    }

    private void requireDecodable(byte[] content) {

        try {
            BufferedImage image = ImageIO.read(new ByteArrayInputStream(content));
            if (image == null || image.getWidth() < 1 || image.getHeight() < 1) {
                throw new BusinessException("attachment.image.invalid");
            }
        } catch (IOException ex) {
            throw new BusinessException("attachment.image.invalid");
        }
    }

    private boolean isJpeg(byte[] content) {
        return (content[0] & 0xFF) == 0xFF
                && (content[1] & 0xFF) == 0xD8
                && (content[2] & 0xFF) == 0xFF;
    }

    private boolean isPng(byte[] content) {
        return (content[0] & 0xFF) == 0x89
                && content[1] == 0x50 // P
                && content[2] == 0x4E // N
                && content[3] == 0x47 // G
                && (content[4] & 0xFF) == 0x0D
                && (content[5] & 0xFF) == 0x0A
                && (content[6] & 0xFF) == 0x1A
                && (content[7] & 0xFF) == 0x0A;
    }

    /*
     * ------------------------------------------------------------------
     * Names
     * ------------------------------------------------------------------
     */

    private String resolveTitle(AttachmentUploadDto dto, String originalName) {

        String provided = dto != null ? dto.getTitle() : null;

        if (provided != null && !provided.isBlank()) {
            return provided.trim();
        }

        return originalName;
    }

    /**
     * Keeps only the file name part of a client path (no directories,
     * no traversal) and caps its length.
     */
    private String sanitizeFileName(String originalFileName) {

        if (originalFileName == null || originalFileName.isBlank()) {
            return "image";
        }

        String name = java.nio.file.Path.of(originalFileName)
                .getFileName()
                .toString()
                .trim();

        if (name.isEmpty()) {
            return "image";
        }

        return name.length() > 100
                ? name.substring(name.length() - 100)
                : name;
    }

    private Attachment findImage(Long attachmentId) {

        return attachmentRepository
                .findById(attachmentId)
                .orElseThrow(() -> new BusinessException("attachment.not.found"));
    }
}
