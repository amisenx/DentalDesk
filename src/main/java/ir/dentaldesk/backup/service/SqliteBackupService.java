package ir.dentaldesk.backup.service;

import ir.dentaldesk.backup.util.BackupPaths;
import ir.dentaldesk.exception.BusinessException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import javax.sql.DataSource;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.List;

/**
 * Consistent SQLite snapshot via the JDBC {@code backup to} /
 * {@code restore from} commands. This project stores clinic data in
 * SQLite (see {@code application.yaml}); PostgreSQL dump tools are
 * not used because they would not read the live database.
 */
@Service
@RequiredArgsConstructor
public class SqliteBackupService {

    static final List<String> REQUIRED_TABLES = List.of(
            "TBL_PATIENT",
            "TBL_DENTAL_RECORD",
            "TBL_TREATMENT_SESSION",
            "TBL_TREATMENT_SESSION_TOOTH",
            "TBL_ATTACHMENT",
            "TBL_CLINIC_SETTING"
    );

    private final DataSource dataSource;
    private final BackupPaths paths;

    public void dumpTo(Path dest) {
        try {
            Files.createDirectories(dest.getParent());
            Files.deleteIfExists(dest);
            try (Connection connection = dataSource.getConnection();
                 Statement statement = connection.createStatement()) {
                statement.execute("PRAGMA wal_checkpoint(FULL)");
                statement.executeUpdate("VACUUM INTO " + quoted(dest));
            }
            validateDump(dest);
        } catch (BusinessException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new BusinessException("backup.database.failed");
        }
    }

    public void restoreFrom(Path dump) {
        validateDump(dump);
        try (Connection connection = dataSource.getConnection();
             Statement statement = connection.createStatement()) {
            statement.execute("PRAGMA wal_checkpoint(FULL)");
            statement.executeUpdate("restore from " + quoted(dump));
        } catch (BusinessException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new BusinessException("backup.restore.database.failed");
        }
    }

    public void validateDump(Path dump) {
        if (dump == null || !Files.isRegularFile(dump)) {
            throw new BusinessException("backup.database.missing");
        }
        String url = "jdbc:sqlite:" + dump.toAbsolutePath();
        try (Connection connection = DriverManager.getConnection(url);
             Statement statement = connection.createStatement();
             ResultSet rs = statement.executeQuery(
                     "SELECT name FROM sqlite_master WHERE type='table'")) {
            java.util.Set<String> names = new java.util.HashSet<>();
            while (rs.next()) {
                String name = rs.getString(1);
                if (name != null) {
                    names.add(name.toUpperCase(java.util.Locale.ROOT));
                }
            }
            for (String table : REQUIRED_TABLES) {
                if (!names.contains(table.toUpperCase(java.util.Locale.ROOT))) {
                    throw new BusinessException("backup.database.invalid");
                }
            }
        } catch (BusinessException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new BusinessException("backup.database.invalid");
        }
    }

    public String engineVersion() {
        try (Connection connection = dataSource.getConnection();
             Statement statement = connection.createStatement();
             ResultSet rs = statement.executeQuery("select sqlite_version()")) {
            if (rs.next()) {
                return "sqlite-" + rs.getString(1);
            }
        } catch (Exception ignored) {
            // Reported as unknown rather than failing a backup.
        }
        return "sqlite";
    }

    public Path liveDatabase() {
        return paths.databaseFile();
    }

    private static String quoted(Path path) {
        String absolute = path.toAbsolutePath().toString().replace("'", "''");
        return "'" + absolute + "'";
    }
}
