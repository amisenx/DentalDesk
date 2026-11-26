package ir.dentaldesk.backup.util;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.nio.file.Path;
import java.util.Locale;

/**
 * Resolves live SQLite, attachment, and backup locations from the
 * existing application configuration.
 */
@Component
public class BackupPaths {

    @Value("${spring.datasource.url}")
    private String jdbcUrl;

    @Value("${dentaldesk.storage.attachment-dir:./uploads/attachments}")
    private String attachmentDir;

    @Value("${dentaldesk.backup.default-destination:}")
    private String configuredDefaultDestination;

    public Path databaseFile() {
        String url = jdbcUrl == null ? "jdbc:sqlite:dentaldesk.db" : jdbcUrl.trim();
        if (url.startsWith("jdbc:sqlite:")) {
            url = url.substring("jdbc:sqlite:".length());
        }
        return Path.of(url).toAbsolutePath().normalize();
    }

    public Path attachmentDir() {
        return Path.of(attachmentDir).toAbsolutePath().normalize();
    }

    /**
     * Directory copied into the archive as {@code uploads/}. Prefer the
     * parent named {@code uploads} so X-rays and documents stay together.
     */
    public Path uploadsRoot() {
        Path attachments = attachmentDir();
        Path parent = attachments.getParent();
        if (parent != null && "uploads".equalsIgnoreCase(name(parent))) {
            return parent;
        }
        return attachments;
    }

    public Path defaultDestination() {
        if (configuredDefaultDestination != null && !configuredDefaultDestination.isBlank()) {
            return Path.of(configuredDefaultDestination).toAbsolutePath().normalize();
        }
        return Path.of(System.getProperty("user.home"), "Documents", "DentalDesk", "Backups")
                .toAbsolutePath()
                .normalize();
    }

    public Path machineKeyFile() {
        Path parent = databaseFile().getParent();
        if (parent == null) {
            parent = Path.of(".").toAbsolutePath();
        }
        return parent.resolve(".dentaldesk-backup.key");
    }

    public Path workDir() {
        Path parent = databaseFile().getParent();
        if (parent == null) {
            parent = Path.of(".").toAbsolutePath();
        }
        return parent.resolve(".dentaldesk-backup-work");
    }

    public Path safetyDir() {
        Path parent = databaseFile().getParent();
        if (parent == null) {
            parent = Path.of(".").toAbsolutePath();
        }
        return parent.resolve(".dentaldesk-safety");
    }

    private static String name(Path path) {
        Path file = path.getFileName();
        return file == null ? "" : file.toString().toLowerCase(Locale.ROOT);
    }
}
