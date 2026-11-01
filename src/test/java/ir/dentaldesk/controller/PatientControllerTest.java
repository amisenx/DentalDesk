package ir.dentaldesk.controller;

import ir.dentaldesk.TestData;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.service.PatientService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(PatientController.class)
class PatientControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private PatientService patientService;

    @Test
    void saveReturns201WithBody() throws Exception {

        given(patientService.save(any()))
                .willReturn(PatientResponseDto.builder().id(1L).build());

        mockMvc.perform(post("/api/patients")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "patient": {
                                    "firstName": "سارا",
                                    "lastName": "احمدی",
                                    "mobileNumber": "09120000001",
                                    "gender": "FEMALE"
                                  },
                                  "dentalRecord": {
                                    "hasDrugAllergy": false,
                                    "hasFoodAllergy": false,
                                    "heartDisease": false,
                                    "highBloodPressure": false,
                                    "diabetes": false,
                                    "hepatitis": false,
                                    "hiv": false,
                                    "thyroidDisease": false,
                                    "bleedingDisorder": false,
                                    "kidneyDisease": false,
                                    "pregnancy": false,
                                    "smoker": false,
                                    "previousSurgery": false,
                                    "orthodonticHistory": false,
                                    "implantHistory": false,
                                    "prosthesisHistory": false,
                                    "scalingHistory": false,
                                    "rootCanalHistory": false,
                                    "gumSurgeryHistory": false,
                                    "jawJointProblem": false,
                                    "teethGrinding": false
                                  }
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(1));

        verify(patientService).save(any());
    }

    @Test
    void saveRejectsInvalidPayload() throws Exception {

        mockMvc.perform(post("/api/patients")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "patient": {
                                    "firstName": "",
                                    "lastName": "احمدی",
                                    "mobileNumber": "not-a-mobile",
                                    "gender": "FEMALE"
                                  },
                                  "dentalRecord": {}
                                }
                                """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("validation.error"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.path").value("/api/patients"));
    }

    @Test
    void businessExceptionsSurfaceAsStructuredJson() throws Exception {

        given(patientService.findById(5L))
                .willThrow(new BusinessException("patient.not.found"));

        mockMvc.perform(get("/api/patients/5"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("patient.not.found"))
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.path").value("/api/patients/5"));
    }

    @Test
    void findAllReturnsPageShape() throws Exception {

        given(patientService.findAll(any()))
                .willReturn(new PageImpl<>(
                        List.of(PatientResponseDto.builder().id(1L).build()),
                        PageRequest.of(0, 20),
                        1
                ));

        mockMvc.perform(get("/api/patients"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content[0].id").value(1))
                .andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    void searchRequiresKeyword() throws Exception {

        mockMvc.perform(get("/api/patients/search"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("missing.parameter"));
    }

    @Test
    void findByRecordNumberDelegatesToService() throws Exception {

        given(patientService.findByRecordNumber("REC-000001"))
                .willReturn(PatientResponseDto.builder().id(9L).build());

        mockMvc.perform(get("/api/patients/record")
                        .param("recordNumber", "REC-000001"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(9));
    }

    @Test
    void deleteReturnsNoContent() throws Exception {

        mockMvc.perform(delete("/api/patients/3"))
                .andExpect(status().isNoContent());

        verify(patientService).delete(3L);
    }

    @Test
    void updateInjectsPathVariableIntoDto() throws Exception {

        given(patientService.update(any()))
                .willReturn(PatientResponseDto.builder().id(3L).build());

        mockMvc.perform(put("/api/patients/3")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "patient": { "firstName": "مریم" },
                                  "dentalRecord": { "dentalRecordId": 1 }
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(3));

        verify(patientService).update(any());
    }

    @Test
    void existsReturnsBoolean() throws Exception {

        given(patientService.exists(7L)).willReturn(true);

        mockMvc.perform(get("/api/patients/7/exists"))
                .andExpect(status().isOk())
                .andExpect(content().string("true"));
    }

    @Test
    void debtorsEndpointReturnsDebtorList() throws Exception {

        given(patientService.findDebtors())
                .willReturn(ir.dentaldesk.dto.DebtorListDto.builder()
                        .entries(List.of(ir.dentaldesk.dto.DebtorListDto.DebtorEntry.builder()
                                .patientId(1L)
                                .patientFullName("سارا احمدی")
                                .recordNumber("REC-000001")
                                .totalCost(java.math.BigDecimal.valueOf(1000))
                                .totalPaid(java.math.BigDecimal.valueOf(400))
                                .totalDebt(java.math.BigDecimal.valueOf(600))
                                .build()))
                        .grandTotalDebt(java.math.BigDecimal.valueOf(600))
                        .build());

        mockMvc.perform(get("/api/patients/debtors"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.entries[0].patientFullName").value("سارا احمدی"))
                .andExpect(jsonPath("$.entries[0].totalDebt").value(600))
                .andExpect(jsonPath("$.grandTotalDebt").value(600));
    }
}
