package ir.dentaldesk.controller;

import ir.dentaldesk.backup.controller.BackupController;
import ir.dentaldesk.backup.dto.BackupJobDto;
import ir.dentaldesk.backup.dto.BackupStatusDto;
import ir.dentaldesk.backup.service.BackupMaintenanceGate;
import ir.dentaldesk.backup.service.BackupService;
import ir.dentaldesk.exception.BusinessException;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(BackupController.class)
class BackupControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private BackupService backupService;

    @MockitoBean
    private BackupMaintenanceGate backupMaintenanceGate;

    @Test
    void statusReturnsBody() throws Exception {
        given(backupService.status()).willReturn(BackupStatusDto.builder()
                .availableCount(2)
                .autoEnabled(true)
                .lastBackupStale(false)
                .passphraseConfigured(true)
                .destination("/tmp/backups")
                .build());

        mockMvc.perform(get("/api/backup/status"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.availableCount").value(2))
                .andExpect(jsonPath("$.autoEnabled").value(true));
    }

    @Test
    void restoreWithoutConfirmIs400() throws Exception {
        given(backupService.startRestore(any(), any(), eq(false)))
                .willThrow(new BusinessException("backup.restore.confirm.required"));

        mockMvc.perform(post("/api/backup/restore")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"path\":\"/tmp/a.zip\",\"passphrase\":\"x\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("backup.restore.confirm.required"));
    }

    @Test
    void createStartsJob() throws Exception {
        given(backupService.startBackup(any(), any())).willReturn(BackupJobDto.builder()
                .id("job-1")
                .operation("BACKUP")
                .percent(0)
                .done(false)
                .success(false)
                .build());

        mockMvc.perform(post("/api/backup"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value("job-1"));
    }
}
