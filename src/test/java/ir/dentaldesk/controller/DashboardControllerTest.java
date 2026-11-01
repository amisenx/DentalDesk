package ir.dentaldesk.controller;

import ir.dentaldesk.dto.DashboardResponseDto;
import ir.dentaldesk.dto.MonthlyStatDto;
import ir.dentaldesk.service.DashboardService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.util.List;

import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(DashboardController.class)
class DashboardControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private DashboardService dashboardService;

    @Test
    void dashboardReturnsAggregatedNumbersAndMonthlySeries() throws Exception {

        given(dashboardService.getDashboard())
                .willReturn(DashboardResponseDto.builder()
                        .totalPatients(12)
                        .newPatientsThisMonth(3)
                        .totalDebt(BigDecimal.valueOf(1500000))
                        .monthIncome(BigDecimal.valueOf(1000000))
                        .monthlyNewPatients(List.of(
                                MonthlyStatDto.builder()
                                        .jalaliYear(1404)
                                        .jalaliMonth(7)
                                        .count(3)
                                        .build()))
                        .monthlyIncome(List.of(
                                MonthlyStatDto.builder()
                                        .jalaliYear(1404)
                                        .jalaliMonth(7)
                                        .amount(BigDecimal.valueOf(1000000))
                                        .build()))
                        .build());

        mockMvc.perform(get("/api/dashboard"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalPatients").value(12))
                .andExpect(jsonPath("$.newPatientsThisMonth").value(3))
                .andExpect(jsonPath("$.totalDebt").value(1500000))
                .andExpect(jsonPath("$.monthIncome").value(1000000))
                .andExpect(jsonPath("$.monthlyNewPatients").isArray())
                .andExpect(jsonPath("$.monthlyNewPatients[0].jalaliMonth").value(7))
                .andExpect(jsonPath("$.monthlyNewPatients[0].count").value(3))
                .andExpect(jsonPath("$.monthlyIncome[0].amount").value(1000000));
    }
}
