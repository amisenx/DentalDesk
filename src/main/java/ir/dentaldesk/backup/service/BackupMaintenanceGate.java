package ir.dentaldesk.backup.service;

import org.springframework.stereotype.Component;

import java.util.concurrent.atomic.AtomicBoolean;

@Component
public class BackupMaintenanceGate {

    private final AtomicBoolean blocked = new AtomicBoolean(false);

    public void block() {
        blocked.set(true);
    }

    public void release() {
        blocked.set(false);
    }

    public boolean isBlocked() {
        return blocked.get();
    }
}
