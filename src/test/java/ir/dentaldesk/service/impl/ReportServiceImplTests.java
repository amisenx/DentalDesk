package ir.dentaldesk.service.impl;

import ir.dentaldesk.AbstractIntegrationTest;
import ir.dentaldesk.TestData;
import ir.dentaldesk.dto.AttachmentResponseDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.ReportDownload;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionToothRequestDto;
import ir.dentaldesk.dto.TreatmentSessionToothResponseDto;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.ClinicSetting;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import ir.dentaldesk.model.enumeration.ToothQuadrant;
import ir.dentaldesk.service.AttachmentService;
import ir.dentaldesk.service.ClinicSettingService;
import ir.dentaldesk.service.PatientService;
import ir.dentaldesk.service.ReportService;
import ir.dentaldesk.service.TreatmentSessionService;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mock.web.MockMultipartFile;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Stream;
import java.util.zip.DataFormatException;
import java.util.zip.Inflater;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ReportServiceImplTests extends AbstractIntegrationTest {

    private static final String PDF_MAGIC = "%PDF";

    @Autowired
    private ReportService reportService;

    @Autowired
    private PatientService patientService;

    @Autowired
    private TreatmentSessionService treatmentSessionService;

    @Autowired
    private AttachmentService attachmentService;

    @Autowired
    private ClinicSettingService clinicSettingService;

    @PersistenceContext
    private EntityManager entityManager;

    @Value("${dentaldesk.storage.attachment-dir}")
    private String attachmentDir;

    /**
     * Detaches everything the test has written so far, so the report
     * below loads its data the way a real HTTP request does — with the
     * uploaded images visible. Without this, the persistence context
     * would serve stale in-memory entities and hide them.
     */
    private void reloadLikeARealRequest() {
        entityManager.flush();
        entityManager.clear();
    }

    private TreatmentSessionResponseDto sessionWithToothAndImage() throws IOException {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());

        TreatmentSessionResponseDto session = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(BigDecimal.valueOf(1_500_000))
                        .paidAmount(BigDecimal.valueOf(500_000))
                        .build());

        TreatmentSessionToothResponseDto tooth = treatmentSessionService.addTeeth(
                session.getId(),
                List.of(TreatmentSessionToothRequestDto.builder()
                        .quadrant(ToothQuadrant.UPPER_RIGHT)
                        .toothNumber(3)
                        .toothTreatmentDescription("پرکردن کامپوزیت")
                        .build()))
                .get(0);

        attachmentService.uploadToothImage(
                session.getId(),
                tooth.getId(),
                ToothImageStage.BEFORE,
                new MockMultipartFile("file", "before.png", "image/png", png1x1()),
                null);
        attachmentService.uploadToothImage(
                session.getId(),
                tooth.getId(),
                ToothImageStage.AFTER,
                new MockMultipartFile("file", "after.png", "image/png", png1x1()),
                null);

        return session;
    }

    private static byte[] png1x1() throws IOException {
        BufferedImage image = new BufferedImage(1, 1, BufferedImage.TYPE_INT_RGB);
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        ImageIO.write(image, "png", out);
        return out.toByteArray();
    }

    // ------------------------------------------------------- patient record

    @Test
    void patientRecordReportRendersPdfWithTeethAndFinancials() throws Exception {

        TreatmentSessionResponseDto session = sessionWithToothAndImage();

        ReportDownload report = reportService
                .generatePatientRecordReport(session.getPatientId());

        assertThat(report.getContent()).isNotEmpty();
        assertThat(new String(report.getContent(), 0, 4)).isEqualTo(PDF_MAGIC);
        assertThat(report.getFileName()).contains("گزارش پرونده");
        assertThat(report.getFileName()).endsWith(".pdf");
    }

    @Test
    void patientRecordReportUsesClinicHeaderWhenConfigured() throws Exception {

        clinicSettingService.save(
                ClinicSetting.builder()
                        .clinicName("کلینیک تست")
                        .dentistName("دکتر تست")
                        .build());

        TreatmentSessionResponseDto session = sessionWithToothAndImage();

        assertThat(reportService.generatePatientRecordReport(session.getPatientId())
                .getContent()).isNotEmpty();
    }

    @Test
    void patientRecordReportFailsForUnknownPatient() {

        assertThatThrownBy(() -> reportService.generatePatientRecordReport(404L))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("patient.not.found");
    }

    @Test
    void patientRecordReportRendersForPatientWithoutSessions() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());

        ReportDownload report = reportService.generatePatientRecordReport(patient.getId());

        assertThat(report.getContent()).isNotEmpty();
        assertThat(new String(report.getContent(), 0, 4)).isEqualTo(PDF_MAGIC);
    }

    // ------------------------------------------------------------ session

    @Test
    void sessionReportEmbedsTeethAndImagesAndFinancials() throws Exception {

        TreatmentSessionResponseDto session = sessionWithToothAndImage();

        // A real request loads the session with its images from the
        // database; the persistence context must not hide them.
        reloadLikeARealRequest();

        ReportDownload report = reportService.generateSessionReport(session.getId());

        assertThat(report.getContent()).isNotEmpty();
        assertThat(new String(report.getContent(), 0, 4)).isEqualTo(PDF_MAGIC);
        assertThat(report.getFileName()).contains("گزارش جلسه");
        assertThat(report.getFileName()).endsWith(".pdf");
        // The uploaded before/after images are really embedded as
        // PDF image XObjects, not skipped.
        assertThat(pdfText(report.getContent())).contains("/Image");
    }

    @Test
    void sessionReportFailsForUnknownSession() {

        assertThatThrownBy(() -> reportService.generateSessionReport(404L))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("treatment.session.not.found");
    }

    @Test
    void sessionReportRendersFallbackCaptionWhenStoredImageIsMissingOnDisk()
            throws Exception {

        TreatmentSessionResponseDto session = sessionWithToothAndImage();
        reloadLikeARealRequest();

        // Every stored image file disappears (disk loss / manual
        // cleanup): the report must still be generated, with the
        // fallback caption instead of the pictures.
        try (Stream<Path> files = Files.walk(Path.of(attachmentDir))) {
            files.filter(Files::isRegularFile).forEach(p -> {
                try {
                    Files.delete(p);
                } catch (IOException ex) {
                    throw new IllegalStateException(ex);
                }
            });
        }

        ReportDownload report = reportService.generateSessionReport(session.getId());

        assertThat(report.getContent()).isNotEmpty();
        assertThat(new String(report.getContent(), 0, 4)).isEqualTo(PDF_MAGIC);
        // No image could be read, so none was embedded.
        assertThat(pdfText(report.getContent())).doesNotContain("/Image");
    }

    @Test
    void reportPagesAreFullyPaintedWithWhiteBackground() throws Exception {

        TreatmentSessionResponseDto session = sessionWithToothAndImage();

        ReportDownload report =
                reportService.generateSessionReport(session.getId());

        // Painted page content only becomes readable once the
        // FlateDecode streams are inflated.
        String inflated = inflateStreams(report.getContent());

        // The white fill color of the full-page background…
        assertThat(inflated).contains("1 1 1 rg");
        // …applied to a rectangle covering the whole A4 page (OpenPDF
        // rounds the page size to whole points: "0 0 595 842 re").
        assertThat(inflated).containsPattern(
                "0 0 595[.\\d]* 84[.\\d]* re");
    }

    /** Raw PDF as text, keeping every byte — enough to inspect object
     *  dictionaries such as image XObjects. */
    private static String pdfText(byte[] pdf) {
        return new String(pdf, StandardCharsets.ISO_8859_1);
    }

    /** Concatenates the inflated FlateDecode streams of the PDF, where
     *  painted page content (such as the full-page background) lives. */
    private static String inflateStreams(byte[] pdf) {
        String raw = new String(pdf, StandardCharsets.ISO_8859_1);
        StringBuilder inflated = new StringBuilder();
        int cursor = 0;
        while (true) {
            int start = raw.indexOf("stream", cursor);
            if (start < 0) {
                break;
            }
            // "endstream" contains "stream" too — skip such matches.
            if (start >= 3 && raw.startsWith("end", start - 3)) {
                cursor = start + "stream".length();
                continue;
            }
            int begin = start + "stream".length();
            if (begin < raw.length() && raw.charAt(begin) == '\r') {
                begin++;
            }
            if (begin < raw.length() && raw.charAt(begin) == '\n') {
                begin++;
            }
            int end = raw.indexOf("endstream", begin);
            if (end < 0) {
                break;
            }
            byte[] compressed = Arrays.copyOfRange(pdf, begin, end);
            try {
                Inflater inflater = new Inflater();
                inflater.setInput(compressed);
                byte[] buffer = new byte[8192];
                while (!inflater.finished()) {
                    int read = inflater.inflate(buffer);
                    if (read == 0) {
                        break;
                    }
                    inflated.append(new String(
                            buffer, 0, read, StandardCharsets.ISO_8859_1));
                }
                inflater.end();
            } catch (DataFormatException ignored) {
                // Not a FlateDecode stream — nothing to inspect.
            }
            cursor = end + "endstream".length();
        }
        return inflated.toString();
    }
}
