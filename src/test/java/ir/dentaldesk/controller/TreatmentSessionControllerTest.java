package ir.dentaldesk.controller;

import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.service.TreatmentSessionService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(TreatmentSessionController.class)
class TreatmentSessionControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private TreatmentSessionService treatmentSessionService;

    private TreatmentSessionResponseDto sample(Long id) {
        return TreatmentSessionResponseDto.builder()
                .id(id)
                .patientId(1L)
                .patientFullName("سارا احمدی")
                .recordNumber("REC-000001")
                .dentalRecordId(1L)
                .sessionNumber(1)
                .treatmentDate(LocalDateTime.of(2026, 9, 24, 10, 0))
                .status(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.SCHEDULED)
                .sessionCost(BigDecimal.valueOf(1000))
                .paidAmount(BigDecimal.valueOf(400))
                .remainingAmount(BigDecimal.valueOf(600))
                .build();
    }

    @Test
    void createReturns201() throws Exception {

        given(treatmentSessionService.createSession(any()))
                .willReturn(sample(1L));

        mockMvc.perform(post("/api/treatment-sessions")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "patientId": 1,
                                  "treatmentDate": "2026-09-24T10:00:00",
                                  "sessionCost": 1000,
                                  "paidAmount": 400
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.sessionNumber").value(1))
                .andExpect(jsonPath("$.status").value("SCHEDULED"))
                .andExpect(jsonPath("$.remainingAmount").value(600));
    }

    @Test
    void createAcceptsBareReservationWithoutCost() throws Exception {

        given(treatmentSessionService.createSession(any()))
                .willReturn(sample(1L));

        // Reservation part: only patient + date (+time) — no cost.
        mockMvc.perform(post("/api/treatment-sessions")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "patientId": 1,
                                  "treatmentDate": "2026-09-24T10:00:00"
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("SCHEDULED"));
    }

    @Test
    void createRejectsNegativeCost() throws Exception {

        mockMvc.perform(post("/api/treatment-sessions")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "patientId": 1,
                                  "treatmentDate": "2026-09-24T10:00:00",
                                  "sessionCost": -5
                                }
                                """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("validation.error"));
    }

    @Test
    void updateReturnsUpdatedSession() throws Exception {

        given(treatmentSessionService.updateSession(eq(1L), any()))
                .willReturn(sample(1L));

        mockMvc.perform(put("/api/treatment-sessions/1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"paidAmount\": 600}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1));
    }

    @Test
    void updateAcceptsStatusAndBindsIt() throws Exception {

        given(treatmentSessionService.updateSession(eq(1L), any()))
                .willReturn(sample(1L));

        // Visit part: status + cost are recorded when the patient arrives.
        mockMvc.perform(put("/api/treatment-sessions/1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "status": "COMPLETED",
                                  "sessionCost": 1500000,
                                  "paidAmount": 600000,
                                  "treatmentDescription": "پرکردن دو دندان"
                                }
                                """))
                .andExpect(status().isOk());

        var dtoCaptor = org.mockito.ArgumentCaptor.forClass(
                ir.dentaldesk.dto.TreatmentSessionUpdateDto.class);
        verify(treatmentSessionService).updateSession(eq(1L), dtoCaptor.capture());
        assertThat(dtoCaptor.getValue().getStatus())
                .isEqualTo(ir.dentaldesk.model.enumeration.TreatmentSessionStatus.COMPLETED);
        assertThat(dtoCaptor.getValue().getSessionCost())
                .isEqualByComparingTo("1500000");
    }

    @Test
    void updateRejectsUnknownStatusValue() throws Exception {

        mockMvc.perform(put("/api/treatment-sessions/1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"status\": \"MAYBE\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void deleteReturnsNoContent() throws Exception {

        mockMvc.perform(delete("/api/treatment-sessions/1"))
                .andExpect(status().isNoContent());

        verify(treatmentSessionService).deleteSession(1L);
    }

    @Test
    void byPatientReturnsSessions() throws Exception {

        given(treatmentSessionService.findByPatient(1L))
                .willReturn(List.of(sample(1L)));

        mockMvc.perform(get("/api/treatment-sessions/patient/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].patientFullName").value("سارا احمدی"));
    }

    @Test
    void byRecordReturnsSessions() throws Exception {

        given(treatmentSessionService.findByDentalRecord(1L))
                .willReturn(List.of(sample(1L)));

        mockMvc.perform(get("/api/treatment-sessions/record/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].recordNumber").value("REC-000001"));
    }

    @Test
    void searchBindsAndReturnsSessions() throws Exception {

        given(treatmentSessionService.search(
                any(), any(), any(), any(), any()))
                .willReturn(List.of(sample(1L)));

        mockMvc.perform(get("/api/treatment-sessions/search")
                        .queryParam("from", "2026-10-01")
                        .queryParam("to", "2026-10-31")
                        .queryParam("recordNumber", "REC-000001")
                        .queryParam("patientName", "سارا")
                        .queryParam("status", "COMPLETED"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1))
                .andExpect(jsonPath("$[0].patientFullName").value("سارا احمدی"));

        verify(treatmentSessionService).search(
                java.time.LocalDate.of(2026, 10, 1),
                java.time.LocalDate.of(2026, 10, 31),
                "REC-000001",
                "سارا",
                ir.dentaldesk.model.enumeration.TreatmentSessionStatus.COMPLETED);
    }

    @Test
    void searchWorksBareWithoutCriteria() throws Exception {

        given(treatmentSessionService.search(
                any(), any(), any(), any(), any()))
                .willReturn(List.of());

        mockMvc.perform(get("/api/treatment-sessions/search"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(0));
    }

    @Test
    void dayReturnsSessionsOfThatDate() throws Exception {

        given(treatmentSessionService.findByDay(java.time.LocalDate.of(2026, 10, 14)))
                .willReturn(List.of(sample(1L)));

        mockMvc.perform(get("/api/treatment-sessions/day/2026-10-14"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1))
                .andExpect(jsonPath("$[0].status").value("SCHEDULED"));

        verify(treatmentSessionService).findByDay(java.time.LocalDate.of(2026, 10, 14));
    }

    @Test
    void debtEndpointReturnsPlainAmount() throws Exception {

        given(treatmentSessionService.calculateSessionDebt(1L))
                .willReturn(BigDecimal.valueOf(600));

        mockMvc.perform(get("/api/treatment-sessions/1/debt"))
                .andExpect(status().isOk())
                .andExpect(content().json("600"));
    }

    // ------------------------------------------------------------------- teeth

    private ir.dentaldesk.dto.TreatmentSessionToothResponseDto toothSample(Long id) {
        return ir.dentaldesk.dto.TreatmentSessionToothResponseDto.builder()
                .id(id)
                .quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT)
                .toothNumber(3)
                .toothTreatmentDescription("پرکردن کامپوزیت")
                .beforeImages(List.of())
                .afterImages(List.of())
                .sessionId(1L)
                .sessionNumber(1)
                .build();
    }

    @Test
    void addTeethReturns201WithList() throws Exception {

        given(treatmentSessionService.addTeeth(eq(1L), any()))
                .willReturn(List.of(toothSample(10L)));

        mockMvc.perform(post("/api/treatment-sessions/1/teeth")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                [
                                  {
                                    "quadrant": "UPPER_RIGHT",
                                    "toothNumber": 3,
                                    "toothTreatmentDescription": "پرکردن کامپوزیت"
                                  }
                                ]
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$[0].id").value(10))
                .andExpect(jsonPath("$[0].quadrant").value("UPPER_RIGHT"))
                .andExpect(jsonPath("$[0].toothNumber").value(3))
                .andExpect(jsonPath("$[0].beforeImages").isArray());
    }

    @Test
    void addTeethRejectsInvalidToothNumber() throws Exception {

        mockMvc.perform(post("/api/treatment-sessions/1/teeth")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                [
                                  { "quadrant": "UPPER_RIGHT", "toothNumber": 9 }
                                ]
                                """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("validation.error"));
    }

    @Test
    void addTeethRequiresQuadrant() throws Exception {

        mockMvc.perform(post("/api/treatment-sessions/1/teeth")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                [ { "toothNumber": 3 } ]
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void findTeethReturnsList() throws Exception {

        given(treatmentSessionService.findTeeth(1L))
                .willReturn(List.of(toothSample(10L)));

        mockMvc.perform(get("/api/treatment-sessions/1/teeth"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].toothTreatmentDescription").value("پرکردن کامپوزیت"));
    }

    @Test
    void updateToothReturnsUpdatedTooth() throws Exception {

        given(treatmentSessionService.updateTooth(eq(1L), eq(10L), any()))
                .willReturn(toothSample(10L));

        mockMvc.perform(put("/api/treatment-sessions/1/teeth/10")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "quadrant": "UPPER_RIGHT",
                                  "toothNumber": 3,
                                  "toothNotes": "نیاز به روکش"
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(10));
    }

    @Test
    void deleteToothReturnsNoContent() throws Exception {

        mockMvc.perform(delete("/api/treatment-sessions/1/teeth/10"))
                .andExpect(status().isNoContent());

        verify(treatmentSessionService).deleteTooth(1L, 10L);
    }

    @Test
    void toothImagesReturnsGroupedByStage() throws Exception {

        given(treatmentSessionService.findToothImages(1L, 10L))
                .willReturn(ir.dentaldesk.dto.ToothImagesResponseDto.builder()
                        .toothId(10L)
                        .beforeImages(List.of())
                        .afterImages(List.of())
                        .build());

        mockMvc.perform(get("/api/treatment-sessions/1/teeth/10/images"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.toothId").value(10))
                .andExpect(jsonPath("$.beforeImages").isArray())
                .andExpect(jsonPath("$.afterImages").isArray());
    }

    @Test
    void toothHistoryRequiresAllParameters() throws Exception {

        given(treatmentSessionService.findToothHistory(
                eq(1L),
                eq(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT),
                eq(3)))
                .willReturn(List.of(toothSample(10L)));

        mockMvc.perform(get("/api/treatment-sessions/tooth-history")
                        .param("patientId", "1")
                        .param("quadrant", "UPPER_RIGHT")
                        .param("toothNumber", "3"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].sessionId").value(1));

        // Missing quadrant → 400.
        mockMvc.perform(get("/api/treatment-sessions/tooth-history")
                        .param("patientId", "1")
                        .param("toothNumber", "3"))
                .andExpect(status().isBadRequest());
    }
}
