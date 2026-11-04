package ir.dentaldesk.controller;

import ir.dentaldesk.dto.ClinicSettingResponseDto;
import ir.dentaldesk.dto.mapper.ClinicSettingMapper;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.ClinicSetting;
import ir.dentaldesk.service.ClinicSettingService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.Optional;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(ClinicSettingController.class)
class ClinicSettingControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ClinicSettingService clinicSettingService;

    @MockitoBean
    private ClinicSettingMapper clinicSettingMapper;

    private ClinicSetting entity() {
        return ClinicSetting.builder()
                .id(1L)
                .clinicName("کلینیک مهر")
                .dentistName("دکتر محمدی")
                .build();
    }

    @Test
    void getSettingReturns404WhenMissing() throws Exception {

        given(clinicSettingService.getSetting()).willReturn(Optional.empty());

        mockMvc.perform(get("/api/clinic-settings"))
                .andExpect(status().isNotFound());
    }

    @Test
    void getSettingReturnsBodyWhenPresent() throws Exception {

        given(clinicSettingService.getSetting())
                .willReturn(Optional.of(entity()));
        given(clinicSettingMapper.toResponseDto(any()))
                .willReturn(ClinicSettingResponseDto.builder()
                        .id(1L)
                        .clinicName("کلینیک مهر")
                        .dentistName("دکتر محمدی")
                        .build());

        mockMvc.perform(get("/api/clinic-settings"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.clinicName").value("کلینیک مهر"))
                .andExpect(jsonPath("$.dentistName").value("دکتر محمدی"));
    }

    @Test
    void saveReturns201() throws Exception {

        given(clinicSettingService.save(any())).willReturn(entity());
        given(clinicSettingMapper.toEntity(any())).willReturn(entity());
        given(clinicSettingMapper.toResponseDto(any()))
                .willReturn(ClinicSettingResponseDto.builder()
                        .id(1L)
                        .clinicName("کلینیک مهر")
                        .build());

        mockMvc.perform(post("/api/clinic-settings")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "clinicName": "کلینیک مهر",
                                  "dentistName": "دکتر محمدی"
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(1));
    }

    @Test
    void saveTwiceSurfacesAlreadyExistsError() throws Exception {

        given(clinicSettingService.save(any()))
                .willThrow(new BusinessException("clinic.setting.already.exists"));

        mockMvc.perform(post("/api/clinic-settings")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("clinic.setting.already.exists"));
    }

    @Test
    void updateReturnsUpdatedSetting() throws Exception {

        given(clinicSettingService.update(any())).willReturn(entity());
        given(clinicSettingMapper.toEntity(any())).willReturn(entity());
        given(clinicSettingMapper.toResponseDto(any()))
                .willReturn(ClinicSettingResponseDto.builder()
                        .id(1L)
                        .clinicName("کلینیک مهر")
                        .build());

        mockMvc.perform(put("/api/clinic-settings")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"clinicName\": \"کلینیک مهر\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1));
    }

    @Test
    void deleteReturnsNoContent() throws Exception {

        mockMvc.perform(delete("/api/clinic-settings"))
                .andExpect(status().isNoContent());

        verify(clinicSettingService).delete();
    }
}
