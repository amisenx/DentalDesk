package ir.dentaldesk.backup.controller;

import ir.dentaldesk.backup.dto.*;
import ir.dentaldesk.backup.entity.BackupType;
import ir.dentaldesk.backup.service.BackupService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/backup")
@RequiredArgsConstructor
public class BackupController {

    private final BackupService backupService;

    @GetMapping("/status")
    public BackupStatusDto status() {
        return backupService.status();
    }

    @GetMapping("/settings")
    public BackupSettingsDto settings() {
        return backupService.settings();
    }

    @PutMapping("/settings")
    public BackupSettingsDto updateSettings(@RequestBody @Valid BackupSettingsUpdateDto dto) {
        return backupService.updateSettings(dto);
    }

    @PostMapping
    public BackupJobDto create() {
        return backupService.startBackup(BackupType.MANUAL, null);
    }

    @GetMapping("/jobs/{id}")
    public BackupJobDto job(@PathVariable String id) {
        return backupService.job(id);
    }

    @GetMapping("/history")
    public List<BackupRecordDto> history() {
        return backupService.history();
    }

    @GetMapping("/history/{id}")
    public BackupRecordDto one(@PathVariable Long id) {
        return backupService.one(id);
    }

    @DeleteMapping("/history/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        backupService.delete(id);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/inspect")
    public BackupJobDto inspect(@RequestBody BackupPathRequest request) {
        return backupService.startInspect(request.getPath(), request.getPassphrase());
    }

    @PostMapping("/restore")
    public BackupJobDto restore(@RequestBody BackupPathRequest request) {
        boolean confirm = Boolean.TRUE.equals(request.getConfirm());
        return backupService.startRestore(request.getPath(), request.getPassphrase(), confirm);
    }
}
