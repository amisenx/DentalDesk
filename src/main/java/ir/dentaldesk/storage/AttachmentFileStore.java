package ir.dentaldesk.storage;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.UUID;

/**
 * Physical storage of tooth images inside the configured attachment
 * directory. Files are stored under generated, collision-free names so
 * client-supplied names can never traverse paths.
 */
@Component
@Slf4j
public class AttachmentFileStore {

    @Value("${dentaldesk.storage.attachment-dir:./uploads/attachments}")
    private String attachmentDir;

    /**
     * Writes the given bytes under a fresh UUID name with the supplied
     * (server-derived) extension and returns the storage key.
     */
    public String store(byte[] content, String extension) throws IOException {

        Path directory = Path.of(attachmentDir);
        Files.createDirectories(directory);

        String storedName = UUID.randomUUID() + extension;
        Path target = directory.resolve(storedName);
        Files.write(target, content);

        return storedName;
    }

    public byte[] read(String storedName) throws IOException {
        return Files.readAllBytes(resolve(storedName));
    }

    /**
     * Best-effort physical deletion; a failure never breaks clinical
     * flows, it is logged for manual cleanup instead.
     */
    public void deleteQuietly(String storedName) {

        if (storedName == null || storedName.isBlank()) {
            return;
        }

        try {
            Files.deleteIfExists(resolve(storedName));
        } catch (IOException ex) {
            log.warn("Could not remove stored image file: {}", storedName, ex);
        } catch (RuntimeException ex) {
            // The key does not follow the generated convention (e.g.
            // legacy data) — nothing to delete, nothing to break.
            log.warn("Skipping removal of stored image file {}: {}",
                    storedName, ex.getMessage());
        }
    }

    /**
     * Resolves a storage key inside the attachment directory; the
     * generated-key convention makes traversal impossible, and any
     * path-like input is rejected defensively. Both sides are compared
     * as absolute paths — the configured directory may be relative
     * (e.g. ./uploads/attachments).
     */
    private Path resolve(String storedName) {

        Path base = Path.of(attachmentDir).toAbsolutePath().normalize();

        Path resolved = base.resolve(storedName).normalize();

        if (!resolved.startsWith(base)) {
            throw new IllegalArgumentException("Invalid storage key");
        }

        return resolved;
    }
}
