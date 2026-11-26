package ir.dentaldesk.backup.service;

import ir.dentaldesk.backup.util.BackupIo;
import ir.dentaldesk.backup.util.BackupPaths;
import ir.dentaldesk.exception.BusinessException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.ArrayList;
import java.util.List;

@Service
@RequiredArgsConstructor
public class FileBackupService {

    private final BackupPaths paths;

    public Path uploadsRoot() {
        return paths.uploadsRoot();
    }

    public void copyUploadsTo(Path targetUploads) {
        try {
            BackupIo.copyDirectory(paths.uploadsRoot(), targetUploads);
        } catch (IOException ex) {
            throw new BusinessException("backup.files.failed");
        }
    }

    public void restoreUploadsFrom(Path sourceUploads) {
        Path live = paths.uploadsRoot();
        Path safety = paths.safetyDir().resolve("uploads-prev");
        try {
            BackupIo.deleteRecursively(safety);
            if (Files.exists(live)) {
                Files.createDirectories(safety.getParent());
                Files.move(live, safety, StandardCopyOption.REPLACE_EXISTING);
            }
            Files.createDirectories(live.getParent());
            BackupIo.copyDirectory(sourceUploads, live);
            BackupIo.deleteRecursively(safety);
        } catch (Exception ex) {
            try {
                if (Files.exists(safety)) {
                    BackupIo.deleteRecursively(live);
                    Files.move(safety, live, StandardCopyOption.REPLACE_EXISTING);
                }
            } catch (IOException ignored) {
                // The original error is the one callers must see.
            }
            throw new BusinessException("backup.restore.files.failed");
        }
    }

    public List<FileDigest> digestTree(Path root, String archivePrefix) {
        List<FileDigest> out = new ArrayList<>();
        if (!Files.exists(root)) {
            return out;
        }
        try (var walk = Files.walk(root)) {
            for (Path path : walk.filter(Files::isRegularFile).toList()) {
                String relative = root.relativize(path).toString().replace('\\', '/');
                String archivePath = archivePrefix.endsWith("/")
                        ? archivePrefix + relative
                        : archivePrefix + "/" + relative;
                out.add(new FileDigest(archivePath, BackupIo.sha256(path), Files.size(path)));
            }
        } catch (IOException ex) {
            throw new BusinessException("backup.files.failed");
        }
        return out;
    }

    public record FileDigest(String path, String sha256, long bytes) {
    }
}
