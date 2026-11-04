package ir.dentaldesk.controller;

import ir.dentaldesk.dto.AttachmentResponseDto;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import ir.dentaldesk.service.AttachmentService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDateTime;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(AttachmentController.class)
class AttachmentControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AttachmentService attachmentService;

    private AttachmentResponseDto sample(Long id) {
        return AttachmentResponseDto.builder()
                .id(id)
                .title("تصویر دندان")
                .fileName("tooth.png")
                .fileSize(100L)
                .fileType(ir.dentaldesk.model.enumeration.FileType.IMAGE)
                .stage(ToothImageStage.BEFORE)
                .toothId(5L)
                .sessionId(2L)
                .uploadedAt(LocalDateTime.of(2026, 9, 24, 10, 0))
                .build();
    }

    @Test
    void uploadAcceptsMultipartAndReturns201() throws Exception {

        given(attachmentService.uploadToothImage(
                eq(2L), eq(5L), eq(ToothImageStage.BEFORE), any(), any()))
                .willReturn(sample(1L));

        mockMvc.perform(multipart(
                                "/api/treatment-sessions/2/teeth/5/images")
                        .file(new MockMultipartFile(
                                "file",
                                "tooth.png",
                                "image/png",
                                "image-bytes".getBytes()))
                        .param("stage", "BEFORE"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.stage").value("BEFORE"))
                .andExpect(jsonPath("$.toothId").value(5))
                .andExpect(jsonPath("$.sessionId").value(2));
    }

    @Test
    void uploadWithoutStageFails() throws Exception {

        mockMvc.perform(multipart(
                        "/api/treatment-sessions/2/teeth/5/images")
                        .file(new MockMultipartFile(
                                "file", "tooth.png", "image/png",
                                "image-bytes".getBytes())))
                .andExpect(status().isBadRequest());
    }

    @Test
    void findByPatientReturnsList() throws Exception {

        given(attachmentService.findByPatient(3L))
                .willReturn(List.of(sample(1L)));

        mockMvc.perform(get("/api/attachments/patient/3"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].title").value("تصویر دندان"));
    }

    @Test
    void downloadStreamsContentWithDisposition() throws Exception {

        when(attachmentService.findById(1L)).thenReturn(sample(1L));
        when(attachmentService.loadFile(1L)).thenReturn("image-bytes".getBytes());

        mockMvc.perform(get("/api/attachments/1/download"))
                .andExpect(status().isOk())
                .andExpect(header().string("Content-Disposition",
                        org.hamcrest.Matchers.containsString("attachment")))
                .andExpect(header().string("Content-Disposition",
                        org.hamcrest.Matchers.containsString("tooth.png")))
                .andExpect(content().bytes("image-bytes".getBytes()));
    }

    @Test
    void deleteReturnsNoContent() throws Exception {

        mockMvc.perform(delete("/api/attachments/1"))
                .andExpect(status().isNoContent());

        verify(attachmentService).delete(1L);
    }
}
