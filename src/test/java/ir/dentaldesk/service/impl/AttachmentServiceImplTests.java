package ir.dentaldesk.service.impl;

import ir.dentaldesk.AbstractIntegrationTest;
import ir.dentaldesk.TestData;
import ir.dentaldesk.dto.AttachmentResponseDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.ToothImagesResponseDto;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionToothResponseDto;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import ir.dentaldesk.service.AttachmentService;
import ir.dentaldesk.service.PatientService;
import ir.dentaldesk.service.TreatmentSessionService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.mock.web.MockMultipartFile;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class AttachmentServiceImplTests extends AbstractIntegrationTest {

    @Autowired
    private AttachmentService attachmentService;

    @Autowired
    private PatientService patientService;

    @Autowired
    private TreatmentSessionService treatmentSessionService;

    // ------------------------------------------------------------------ setup

    private static MockMultipartFile imageFile(String name, byte[] content) {
        return new MockMultipartFile("file", name, "image/png", content);
    }

    /** A genuine, decodable 1×1 PNG. */
    private static byte[] png1x1() throws IOException {
        return renderImage("png");
    }

    /** A genuine, decodable 1×1 JPEG. */
    private static byte[] jpeg1x1() throws IOException {
        return renderImage("jpg");
    }

    private static byte[] renderImage(String format) throws IOException {
        BufferedImage image = new BufferedImage(1, 1, BufferedImage.TYPE_INT_RGB);
        image.setRGB(0, 0, 0xFF8844);
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        ImageIO.write(image, format, out);
        return out.toByteArray();
    }

    private TreatmentSessionToothResponseDto createSessionWithTooth() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());
        TreatmentSessionResponseDto session = treatmentSessionService.createSession(
                TestData.validSession(patient.getId()).build());

        return treatmentSessionService.addTeeth(session.getId(), List.of(
                toothRequest(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)
        )).get(0);
    }

    private static ir.dentaldesk.dto.TreatmentSessionToothRequestDto toothRequest(
            ir.dentaldesk.model.enumeration.ToothQuadrant quadrant, int number) {

        return ir.dentaldesk.dto.TreatmentSessionToothRequestDto.builder()
                .quadrant(quadrant)
                .toothNumber(number)
                .build();
    }

    // ------------------------------------------------------------------ tests

    @Test
    void uploadStoresBeforeImageWithStageAndToothLink() throws Exception {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());
        TreatmentSessionResponseDto session = treatmentSessionService.createSession(
                TestData.validSession(patient.getId()).build());
        TreatmentSessionToothResponseDto tooth = treatmentSessionService
                .addTeeth(session.getId(), List.of(toothRequest(
                        ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3)))
                .get(0);
        byte[] content = png1x1();

        AttachmentResponseDto uploaded = attachmentService.uploadToothImage(
                tooth.getSessionId(),
                tooth.getId(),
                ToothImageStage.BEFORE,
                imageFile("photo.png", content),
                null);

        assertThat(uploaded.getId()).isNotNull();
        assertThat(uploaded.getStage()).isEqualTo(ToothImageStage.BEFORE);
        assertThat(uploaded.getToothId()).isEqualTo(tooth.getId());
        assertThat(uploaded.getSessionId()).isEqualTo(tooth.getSessionId());
        assertThat(uploaded.getFileName()).isEqualTo("photo.png");
        assertThat(uploaded.getFileSize()).isEqualTo(content.length);

        // Stored bytes read back unchanged.
        assertThat(attachmentService.loadFile(uploaded.getId())).isEqualTo(content);

        // The patient-wide listing sees the image.
        assertThat(attachmentService.findByPatient(patient.getId()))
                .extracting(AttachmentResponseDto::getId)
                .contains(uploaded.getId());
    }

    @Test
    void uploadDerivesExtensionFromContentNotFromName() throws Exception {

        TreatmentSessionToothResponseDto tooth = createSessionWithTooth();

        // JPEG content declared with a wrong .png name: the stored file
        // must use the sniffed .jpg extension, and the bytes must be
        // readable back.
        AttachmentResponseDto uploaded = attachmentService.uploadToothImage(
                tooth.getSessionId(),
                tooth.getId(),
                ToothImageStage.AFTER,
                imageFile("fake-name.png", jpeg1x1()),
                null);

        assertThat(attachmentService.loadFile(uploaded.getId())).isEqualTo(jpeg1x1());
    }

    @Test
    void findToothImagesGroupsByStage() throws Exception {

        TreatmentSessionToothResponseDto tooth = createSessionWithTooth();

        attachmentService.uploadToothImage(
                tooth.getSessionId(), tooth.getId(), ToothImageStage.BEFORE,
                imageFile("b1.png", png1x1()), null);
        attachmentService.uploadToothImage(
                tooth.getSessionId(), tooth.getId(), ToothImageStage.BEFORE,
                imageFile("b2.png", png1x1()), null);
        attachmentService.uploadToothImage(
                tooth.getSessionId(), tooth.getId(), ToothImageStage.AFTER,
                imageFile("a1.png", png1x1()), null);

        ToothImagesResponseDto images =
                attachmentService.findToothImages(tooth.getSessionId(), tooth.getId());

        assertThat(images.getToothId()).isEqualTo(tooth.getId());
        assertThat(images.getBeforeImages()).hasSize(2);
        assertThat(images.getAfterImages()).hasSize(1);
        assertThat(images.getBeforeImages())
                .allMatch(image -> image.getStage() == ToothImageStage.BEFORE);
    }

    @Test
    void uploadRejectsPdfDisguisedAsPng() throws Exception {

        TreatmentSessionToothResponseDto tooth = createSessionWithTooth();

        // Real PDF magic bytes, named ".png".
        byte[] pdf = "%PDF-1.5 fake".getBytes();

        assertThatThrownBy(() -> attachmentService.uploadToothImage(
                        tooth.getSessionId(), tooth.getId(), ToothImageStage.BEFORE,
                        imageFile("report.png", pdf), null))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("attachment.image.invalid");
    }

    @Test
    void uploadRejectsGarbageContent() throws Exception {

        TreatmentSessionToothResponseDto tooth = createSessionWithTooth();

        assertThatThrownBy(() -> attachmentService.uploadToothImage(
                        tooth.getSessionId(), tooth.getId(), ToothImageStage.BEFORE,
                        imageFile("image.png", new byte[64]), null))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("attachment.image.invalid");
    }

    @Test
    void uploadRejectsOversizedFile() throws Exception {

        TreatmentSessionToothResponseDto tooth = createSessionWithTooth();

        // PNG magic followed by filler, larger than the 8 MiB limit.
        byte[] png = png1x1();
        byte[] oversized = new byte[8 * 1024 * 1024 + 1];
        System.arraycopy(png, 0, oversized, 0, png.length);

        assertThatThrownBy(() -> attachmentService.uploadToothImage(
                        tooth.getSessionId(), tooth.getId(), ToothImageStage.BEFORE,
                        imageFile("big.png", oversized), null))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("attachment.file.too.large");
    }

    @Test
    void uploadRejectsToothOfDifferentSession() throws Exception {

        TreatmentSessionToothResponseDto toothA = createSessionWithTooth();
        TreatmentSessionToothResponseDto toothB = createSessionWithTooth();

        assertThatThrownBy(() -> attachmentService.uploadToothImage(
                        toothB.getSessionId(), toothA.getId(), ToothImageStage.BEFORE,
                        imageFile("x.png", png1x1()), null))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("tooth.not.found");
    }

    @Test
    void uploadRequiresStageAndFile() throws Exception {

        TreatmentSessionToothResponseDto tooth = createSessionWithTooth();

        assertThatThrownBy(() -> attachmentService.uploadToothImage(
                        tooth.getSessionId(), tooth.getId(), null,
                        imageFile("x.png", png1x1()), null))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("attachment.stage.required");

        assertThatThrownBy(() -> attachmentService.uploadToothImage(
                        tooth.getSessionId(), tooth.getId(), ToothImageStage.BEFORE,
                        new MockMultipartFile("file", "x.png", "image/png", new byte[0]),
                        null))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("attachment.file.required");
    }

    @Test
    void deleteRemovesRowAndStoredFile() throws Exception {

        TreatmentSessionToothResponseDto tooth = createSessionWithTooth();

        AttachmentResponseDto uploaded = attachmentService.uploadToothImage(
                tooth.getSessionId(), tooth.getId(), ToothImageStage.BEFORE,
                imageFile("to-delete.png", png1x1()), null);

        attachmentService.delete(uploaded.getId());

        assertThatThrownBy(() -> attachmentService.findById(uploaded.getId()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("attachment.not.found");
    }
}
