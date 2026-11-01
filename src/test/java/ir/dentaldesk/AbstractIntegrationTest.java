package ir.dentaldesk;

import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Base class for service-level integration tests.
 * <p>
 * Boots the full application against a throwaway SQLite database and a
 * temporary attachment directory. Every test runs inside a transaction
 * that is rolled back, so no data leaks between tests.
 */
@SpringBootTest
@Transactional
public abstract class AbstractIntegrationTest {

    private static final Path TEST_ROOT = createTestRoot();
    private static final AtomicLong DB_COUNTER = new AtomicLong();

    @DynamicPropertySource
    static void dynamicProperties(DynamicPropertyRegistry registry) {

        String dbFile = TEST_ROOT
                .resolve("test-" + DB_COUNTER.incrementAndGet() + ".db")
                .toAbsolutePath()
                .toString();

        registry.add("spring.datasource.url", () -> "jdbc:sqlite:" + dbFile);
        registry.add("dentaldesk.storage.attachment-dir",
                () -> TEST_ROOT.resolve("uploads").toAbsolutePath().toString());
    }

    private static Path createTestRoot() {
        try {
            return Files.createTempDirectory("dentaldesk-it");
        } catch (IOException ex) {
            throw new IllegalStateException("Could not create test directory", ex);
        }
    }
}
