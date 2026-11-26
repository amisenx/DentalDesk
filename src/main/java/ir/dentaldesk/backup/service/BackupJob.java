package ir.dentaldesk.backup.service;

import ir.dentaldesk.backup.dto.BackupInspectDto;
import ir.dentaldesk.backup.dto.BackupJobDto;
import ir.dentaldesk.exception.BusinessException;

import java.nio.file.Path;
import java.util.UUID;

public class BackupJob {

    private final String id = UUID.randomUUID().toString();
    private final String operation;
    private volatile int percent;
    private volatile String phase = "queued";
    private volatile boolean done;
    private volatile boolean success;
    private volatile String errorKey;
    private volatile String errorMessage;
    private volatile Path resultPath;
    private volatile Long resultBytes;
    private volatile BackupInspectDto inspect;

    public BackupJob(String operation) {
        this.operation = operation;
    }

    public String id() {
        return id;
    }

    public void phase(int percent, String phase) {
        this.percent = percent;
        this.phase = phase;
    }

    public void succeed(Path result, long bytes) {
        this.resultPath = result;
        this.resultBytes = bytes;
        this.percent = 100;
        this.phase = "done";
        this.success = true;
        this.done = true;
    }

    public void succeedInspect(BackupInspectDto inspect) {
        this.inspect = inspect;
        this.percent = 100;
        this.phase = "done";
        this.success = true;
        this.done = true;
    }

    public void fail(BusinessException ex, String message) {
        this.errorKey = ex.getErrorKey();
        this.errorMessage = message;
        this.phase = "failed";
        this.success = false;
        this.done = true;
    }

    public void fail(String errorKey, String message) {
        this.errorKey = errorKey;
        this.errorMessage = message;
        this.phase = "failed";
        this.success = false;
        this.done = true;
    }

    public BackupJobDto toDto() {
        return BackupJobDto.builder()
                .id(id)
                .operation(operation)
                .percent(percent)
                .phase(phase)
                .done(done)
                .success(success)
                .errorKey(errorKey)
                .errorMessage(errorMessage)
                .resultPath(resultPath == null ? null : resultPath.toString())
                .resultBytes(resultBytes)
                .inspect(inspect)
                .build();
    }
}
