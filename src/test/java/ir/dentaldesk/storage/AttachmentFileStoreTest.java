package ir.dentaldesk.storage;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.test.util.ReflectionTestUtils;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Regression tests for the storage-key resolution: the attachment
 * directory is RELATIVE in production (./uploads/attachments), and
 * the traversal guard used to reject every key because it compared a
 * relative resolved path against an absolute base.
 */
class AttachmentFileStoreTest {

    @TempDir
    Path tempDir;

    private AttachmentFileStore storeFor(String attachmentDir) {
        AttachmentFileStore store = new AttachmentFileStore();
        ReflectionTestUtils.setField(store, "attachmentDir", attachmentDir);
        return store;
    }

    @Test
    void storeReadAndDeleteWorkWithRelativeAttachmentDir() throws IOException {

        // A genuinely relative directory under the module's target/,
        // exactly like the production default ./uploads/attachments.
        String relative = "target/test-store-"
                + java.util.UUID.randomUUID();
        assertThat(Path.of(relative).isAbsolute()).isFalse();

        try {
            AttachmentFileStore store = storeFor(relative);

            String key = store.store("image-bytes".getBytes(), ".png");

            assertThat(Files.exists(Path.of(relative).resolve(key))).isTrue();
            assertThat(store.read(key)).isEqualTo("image-bytes".getBytes());

            store.deleteQuietly(key);

            assertThat(Files.exists(Path.of(relative).resolve(key))).isFalse();
        } finally {
            // Clean the test directory tree.
            if (Files.exists(Path.of(relative))) {
                try (var walk = Files.walk(Path.of(relative))) {
                    walk.sorted(java.util.Comparator.reverseOrder())
                            .forEach(p -> p.toFile().delete());
                }
            }
        }
    }

    @Test
    void deleteQuietlyNeverThrows() throws IOException {

        AttachmentFileStore store = storeFor(tempDir.toString());

        // Null/blank keys are ignored silently.
        store.deleteQuietly(null);
        store.deleteQuietly("  ");

        // Path traversal is rejected by the resolver, but the quiet
        // deletion contract still holds.
        store.deleteQuietly("../../etc/passwd");

        // Non-existent keys are fine too.
        store.deleteQuietly("missing.png");
    }

    @Test
    void pathTraversalIsRejectedForReads() {

        AttachmentFileStore store = storeFor(tempDir.toString());

        assertThatThrownBy(() -> store.read("../../outside.txt"))
                .isInstanceOf(IllegalArgumentException.class);
    }
}
