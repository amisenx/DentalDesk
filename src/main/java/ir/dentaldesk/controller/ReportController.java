package ir.dentaldesk.controller;

import ir.dentaldesk.dto.ReportDownload;
import ir.dentaldesk.service.ReportService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;

/**
 * The two clinical reports, generated on demand from the latest
 * persisted data and returned as downloadable PDF attachments —
 * never as an on-screen preview.
 */
@RestController
@RequestMapping("/api/reports")
@RequiredArgsConstructor
public class ReportController {

    private final ReportService reportService;

    /**
     * Comprehensive medical record report of one patient.
     */
    @GetMapping(value = "/patient-record/{patientId}", produces = MediaType.APPLICATION_PDF_VALUE)
    public ResponseEntity<byte[]> patientRecordReport(@PathVariable Long patientId) {

        ReportDownload report =
                reportService.generatePatientRecordReport(patientId);

        return pdfResponse(report);
    }

    /**
     * Comprehensive report of one treatment session, including the
     * treated teeth and their before/after images.
     */
    @GetMapping(value = "/session/{sessionId}", produces = MediaType.APPLICATION_PDF_VALUE)
    public ResponseEntity<byte[]> sessionReport(@PathVariable Long sessionId) {

        ReportDownload report =
                reportService.generateSessionReport(sessionId);

        return pdfResponse(report);
    }

    private ResponseEntity<byte[]> pdfResponse(ReportDownload report) {

        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION,
                        ContentDisposition.attachment()
                                .filename(report.getFileName(), StandardCharsets.UTF_8)
                                .build()
                                .toString())
                .contentType(MediaType.APPLICATION_PDF)
                .contentLength(report.getContent().length)
                .body(report.getContent());
    }
}
