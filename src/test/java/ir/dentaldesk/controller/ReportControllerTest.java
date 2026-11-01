package ir.dentaldesk.controller;

import ir.dentaldesk.dto.ReportDownload;
import ir.dentaldesk.service.ReportService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(ReportController.class)
class ReportControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ReportService reportService;

    private static final byte[] PDF_BYTES = "%PDF-1.5 fake-bytes".getBytes();

    @Test
    void patientRecordReportStreamsPdfAsAttachment() throws Exception {

        given(reportService.generatePatientRecordReport(1L))
                .willReturn(ReportDownload.of(PDF_BYTES, "گزارش پرونده REC-000001.pdf"));

        mockMvc.perform(get("/api/reports/patient-record/1"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_PDF))
                .andExpect(header().string("Content-Disposition",
                        org.hamcrest.Matchers.startsWith("attachment")))
                .andExpect(content().bytes(PDF_BYTES));
    }

    @Test
    void sessionReportStreamsPdfAsAttachment() throws Exception {

        given(reportService.generateSessionReport(7L))
                .willReturn(ReportDownload.of(PDF_BYTES, "گزارش جلسه 3.pdf"));

        mockMvc.perform(get("/api/reports/session/7"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_PDF))
                .andExpect(header().string("Content-Disposition",
                        org.hamcrest.Matchers.startsWith("attachment")))
                .andExpect(content().bytes(PDF_BYTES));
    }

    @Test
    void filenamesCarryTheReportIdentity() throws Exception {

        given(reportService.generatePatientRecordReport(1L))
                .willReturn(ReportDownload.of(PDF_BYTES, "گزارش پرونده REC-000001.pdf"));

        // The Persian filename is RFC 5987-encoded, but the UTF-8
        // percent-encoded record number must be part of it.
        mockMvc.perform(get("/api/reports/patient-record/1"))
                .andExpect(header().string("Content-Disposition",
                        org.hamcrest.Matchers.containsString("REC-000001")));
    }
}
