package ir.dentaldesk.backup.service;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.node.ArrayNode;
import tools.jackson.databind.node.ObjectNode;
import ir.dentaldesk.backup.dto.*;
import ir.dentaldesk.backup.entity.*;
import ir.dentaldesk.backup.repository.BackupRecordRepository;
import ir.dentaldesk.backup.repository.BackupSettingsRepository;
import ir.dentaldesk.backup.util.BackupCrypto;
import ir.dentaldesk.backup.util.BackupIo;
import ir.dentaldesk.backup.util.BackupPaths;
import ir.dentaldesk.exception.BusinessException;
import jakarta.annotation.PostConstruct;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.MessageSource;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.Duration;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.stream.Stream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import java.util.zip.ZipOutputStream;

@Service
@RequiredArgsConstructor
@Slf4j
public class BackupService {

    public static final int FORMAT_VERSION = 1;
    public static final String APP_VERSION = "1.0.0";
    private static final byte[] MAGIC = "DDBACK01".getBytes(StandardCharsets.US_ASCII);
    private static final DateTimeFormatter FILE_STAMP =
            DateTimeFormatter.ofPattern("yyyy-MM-dd_HHmmss");

    private final BackupSettingsRepository settingsRepository;
    private final BackupRecordRepository recordRepository;
    private final SqliteBackupService sqliteBackupService;
    private final FileBackupService fileBackupService;
    private final BackupEncryptionService encryptionService;
    private final BackupPaths paths;
    private final BackupMaintenanceGate gate;
    private final ObjectMapper objectMapper;
    private final MessageSource messageSource;

    @PersistenceContext
    private EntityManager entityManager;

    private final ExecutorService worker = Executors.newSingleThreadExecutor(r -> {
        Thread thread = new Thread(r, "dentaldesk-backup");
        thread.setDaemon(true);
        return thread;
    });
    private final ConcurrentHashMap<String, BackupJob> jobs = new ConcurrentHashMap<>();
    private volatile BackupJob latestJob;
    private final Object lock = new Object();

    @PostConstruct
    void cleanupLeftovers() {
        try {
            Path work = paths.workDir();
            if (Files.isDirectory(work)) {
                try (Stream<Path> stream = Files.list(work)) {
                    stream.filter(p -> p.getFileName().toString().endsWith(".tmp"))
                            .forEach(p -> {
                                try {
                                    Files.deleteIfExists(p);
                                } catch (IOException ignored) {
                                    // leftover temp files are best-effort
                                }
                            });
                }
            }
        } catch (IOException ignored) {
            log.warn("Could not clean leftover backup temp files");
        }
    }

    public BackupSettingsDto settings() {
        return toDto(ensureSettings());
    }

    @Transactional
    public BackupSettingsDto updateSettings(BackupSettingsUpdateDto dto) {
        BackupSettings settings = ensureSettings();
        if (dto.getAutoEnabled() != null) {
            settings.setAutoEnabled(dto.getAutoEnabled());
        }
        if (dto.getFrequency() != null) {
            settings.setFrequency(dto.getFrequency());
        }
        if (dto.getDestinationPath() != null) {
            settings.setDestinationPath(normalizeDestination(dto.getDestinationPath()));
        }
        if (dto.getFallbackPath() != null) {
            settings.setFallbackPath(dto.getFallbackPath().isBlank()
                    ? null
                    : normalizeDestination(dto.getFallbackPath()));
        }
        if (dto.getRetainDaily() != null) {
            settings.setRetainDaily(Math.max(1, dto.getRetainDaily()));
        }
        if (dto.getRetainWeekly() != null) {
            settings.setRetainWeekly(Math.max(1, dto.getRetainWeekly()));
        }
        if (dto.getRetainMonthly() != null) {
            settings.setRetainMonthly(Math.max(1, dto.getRetainMonthly()));
        }
        if (dto.getPassphrase() != null && !dto.getPassphrase().isBlank()) {
            applyPassphrase(settings, dto.getPassphrase(), dto.getCurrentPassphrase());
        }
        settings.setNextScheduledAt(computeNext(settings.getFrequency(), LocalDateTime.now()));
        settings.setUpdatedAt(LocalDateTime.now());
        return toDto(settingsRepository.save(settings));
    }

    public BackupStatusDto status() {
        BackupSettings settings = ensureSettings();
        Optional<BackupRecord> lastOk = recordRepository
                .findFirstByStatusOrderByFinishedAtDesc(BackupStatus.SUCCESS);
        boolean stale = lastOk
                .map(r -> isStale(r.getFinishedAt(), settings.getFrequency()))
                .orElse(true);
        String warning = null;
        if (!passphraseConfigured(settings)) {
            warning = "backup.passphrase.required";
        } else if (stale) {
            warning = lastOk.isEmpty() ? "backup.never" : "backup.stale";
        }
        BackupJob latest = latestJob;
        return BackupStatusDto.builder()
                .lastSuccessfulAt(lastOk.map(BackupRecord::getFinishedAt).orElse(null))
                .lastStatus(lastOk.map(r -> r.getStatus().name()).orElse("NONE"))
                .availableCount(recordRepository.countByStatus(BackupStatus.SUCCESS))
                .destination(destinationOf(settings).toString())
                .lastSizeBytes(lastOk.map(BackupRecord::getSizeBytes).orElse(null))
                .autoEnabled(settings.isAutoEnabled())
                .lastBackupStale(stale)
                .staleWarning(warning)
                .passphraseConfigured(passphraseConfigured(settings))
                .nextScheduledAt(settings.getNextScheduledAt())
                .job(latest == null ? null : latest.toDto())
                .build();
    }

    public List<BackupRecordDto> history() {
        return recordRepository.findAllByOrderByCreatedAtDesc().stream()
                .map(this::toDto)
                .toList();
    }

    public BackupRecordDto one(Long id) {
        return toDto(record(id));
    }

    @Transactional
    public void delete(Long id) {
        BackupRecord record = record(id);
        Optional<BackupRecord> lastGood = recordRepository
                .findFirstByStatusOrderByFinishedAtDesc(BackupStatus.SUCCESS);
        if (lastGood.isPresent()
                && Objects.equals(lastGood.get().getId(), record.getId())
                && record.getStatus() == BackupStatus.SUCCESS) {
            long successCount = recordRepository.countByStatus(BackupStatus.SUCCESS);
            if (successCount <= 1) {
                throw new BusinessException("backup.delete.last");
            }
        }
        Path file = Path.of(record.getFilePath());
        try {
            Files.deleteIfExists(file);
        } catch (IOException ex) {
            throw new BusinessException("backup.delete.failed");
        }
        recordRepository.delete(record);
    }

    public BackupJobDto startBackup(BackupType type, BackupFrequency scheduleKind) {
        BackupJob job = new BackupJob("BACKUP");
        jobs.put(job.id(), job);
        latestJob = job;
        worker.execute(() -> runBackup(job, type, scheduleKind));
        return job.toDto();
    }

    public BackupJobDto startInspect(String path, String passphrase) {
        BackupJob job = new BackupJob("INSPECT");
        jobs.put(job.id(), job);
        latestJob = job;
        worker.execute(() -> {
            try {
                job.succeedInspect(inspect(path, passphrase));
            } catch (BusinessException ex) {
                job.fail(ex, message(ex));
            } catch (Exception ex) {
                log.warn("Backup inspect failed: {}", ex.toString());
                job.fail("backup.inspect.failed", messageKey("backup.inspect.failed"));
            }
        });
        return job.toDto();
    }

    public BackupJobDto startRestore(String path, String passphrase, boolean confirm) {
        if (!confirm) {
            throw new BusinessException("backup.restore.confirm.required");
        }
        BackupJob job = new BackupJob("RESTORE");
        jobs.put(job.id(), job);
        latestJob = job;
        worker.execute(() -> runRestore(job, path, passphrase));
        return job.toDto();
    }

    public BackupJobDto job(String id) {
        BackupJob job = jobs.get(id);
        if (job == null) {
            throw new BusinessException("backup.job.not.found");
        }
        return job.toDto();
    }

    public BackupInspectDto inspect(String path, String passphrase) {
        Path archive = requireExistingFile(path);
        OpenedArchive opened = openArchive(archive, passphrase);
        try {
            return toInspect(archive, opened);
        } finally {
            opened.close();
        }
    }

    @Transactional(propagation = Propagation.NOT_SUPPORTED)
    public void runDueAutomaticBackup() {
        BackupSettings settings = ensureSettings();
        if (!settings.isAutoEnabled()) {
            return;
        }
        if (!passphraseConfigured(settings)) {
            log.warn("Automatic backup is enabled but no restore passphrase is configured");
            return;
        }
        LocalDateTime now = LocalDateTime.now();
        if (settings.getNextScheduledAt() != null && now.isBefore(settings.getNextScheduledAt())) {
            return;
        }
        BackupJob job = new BackupJob("BACKUP");
        jobs.put(job.id(), job);
        latestJob = job;
        runBackup(job, BackupType.AUTOMATIC, settings.getFrequency());
        settings.setNextScheduledAt(computeNext(settings.getFrequency(), now));
        settings.setUpdatedAt(now);
        settingsRepository.save(settings);
    }

    void runBackup(BackupJob job, BackupType type, BackupFrequency scheduleKind) {
        synchronized (lock) {
            BackupRecord record = BackupRecord.builder()
                    .fileName("pending")
                    .filePath("pending")
                    .type(type)
                    .scheduleKind(type == BackupType.AUTOMATIC ? scheduleKind : null)
                    .status(BackupStatus.IN_PROGRESS)
                    .createdAt(LocalDateTime.now())
                    .build();
            record = recordRepository.save(record);
            Path tmp = null;
            Path finalFile = null;
            try {
                job.phase(5, "prepare");
                BackupSettings settings = ensureSettings();
                if (!passphraseConfigured(settings)) {
                    throw new BusinessException("backup.passphrase.required");
                }
                Path destination = resolveWritableDestination(settings);
                long estimated = estimateSize();
                long usable = BackupIo.usableSpace(destination);
                if (usable < estimated + 50_000_000L) {
                    throw new BusinessException("backup.disk.full");
                }

                job.phase(15, "database");
                Path work = paths.workDir();
                BackupIo.deleteRecursively(work);
                Files.createDirectories(work);
                Path dump = work.resolve("database").resolve("dentaldesk.dump");
                sqliteBackupService.dumpTo(dump);

                job.phase(40, "files");
                Path uploads = work.resolve("uploads");
                fileBackupService.copyUploadsTo(uploads);

                job.phase(55, "metadata");
                ObjectNode metadata = buildMetadata(dump, uploads, type);
                Path metaFile = work.resolve("metadata.json");
                objectMapper.writerWithDefaultPrettyPrinter().writeValue(metaFile, metadata);

                job.phase(70, "archive");
                byte[] zip = zipWork(work);
                byte[] dek = encryptionService.loadOrCreateMachineDek();
                byte[] iv = BackupCrypto.randomBytes(BackupCrypto.IV_BYTES);
                byte[] ciphertext = encryptionService.encrypt(dek, iv, zip);
                encryptionService.wipe(dek);

                ObjectNode header = objectMapper.createObjectNode();
                header.put("formatVersion", FORMAT_VERSION);
                header.put("appVersion", APP_VERSION);
                header.put("cipher", "AES-256-GCM");
                header.put("kdf", "PBKDF2WithHmacSHA256");
                header.put("iterations", settings.getPassphraseIterations());
                header.put("salt", settings.getPassphraseSalt());
                header.put("iv", Base64.getEncoder().encodeToString(iv));
                header.put("wrappedDek", settings.getWrappedDek());
                header.put("sha256", BackupIo.sha256(ciphertext));
                header.put("createdAt", LocalDateTime.now().toString());
                byte[] headerBytes = objectMapper.writeValueAsBytes(header);

                String name = uniqueName(destination, LocalDateTime.now());
                tmp = destination.resolve(name + ".tmp");
                finalFile = destination.resolve(name);
                writeContainer(tmp, headerBytes, ciphertext);

                Path verified = tmp;
                job.phase(90, "verify");
                OpenedArchive opened = openArchive(verified, null);
                opened.close();
                Files.move(tmp, finalFile, StandardCopyOption.ATOMIC_MOVE);
                tmp = null;

                long size = Files.size(finalFile);
                record.setFileName(name);
                record.setFilePath(finalFile.toAbsolutePath().toString());
                record.setStatus(BackupStatus.SUCCESS);
                record.setIntegrity(BackupIntegrity.VERIFIED);
                record.setSizeBytes(size);
                record.setSha256(BackupIo.sha256(finalFile));
                record.setFinishedAt(LocalDateTime.now());
                recordRepository.save(record);
                applyRetention(settings, record.getId());
                job.succeed(finalFile, size);
                log.info("Backup completed: {} ({} bytes)", name, size);
            } catch (BusinessException ex) {
                failRecord(record, ex);
                job.fail(ex, message(ex));
                log.warn("Backup failed: {}", ex.getErrorKey());
            } catch (Exception ex) {
                BusinessException wrapped = new BusinessException("backup.failed");
                failRecord(record, wrapped);
                job.fail(wrapped, message(wrapped));
                log.warn("Backup failed: {}", ex.toString());
            } finally {
                if (tmp != null) {
                    try {
                        Files.deleteIfExists(tmp);
                    } catch (IOException ignored) {
                        // temp file is discarded after a failed backup
                    }
                }
                try {
                    BackupIo.deleteRecursively(paths.workDir());
                } catch (IOException ignored) {
                    // work directory is rebuilt on the next run
                }
            }
        }
    }

    void runRestore(BackupJob job, String path, String passphrase) {
        synchronized (lock) {
            Path safetyDb = null;
            Path safetyUploads = null;
            gate.block();
            try {
                job.phase(5, "validate");
                Path archive = requireExistingFile(path);
                OpenedArchive opened = openArchive(archive, passphrase);
                Path extracted = paths.workDir().resolve("restore");
                BackupIo.deleteRecursively(extracted);
                unzip(opened.zipBytes, extracted);
                Path dump = extracted.resolve("database").resolve("dentaldesk.dump");
                Path uploads = extracted.resolve("uploads");
                sqliteBackupService.validateDump(dump);
                verifyMetadata(extracted, dump, uploads);

                job.phase(25, "safety");
                Path safety = paths.safetyDir();
                BackupIo.deleteRecursively(safety);
                Files.createDirectories(safety);
                safetyDb = safety.resolve("dentaldesk.dump");
                sqliteBackupService.dumpTo(safetyDb);
                safetyUploads = safety.resolve("uploads");
                fileBackupService.copyUploadsTo(safetyUploads);

                job.phase(50, "database");
                entityManager.clear();
                sqliteBackupService.restoreFrom(dump);

                job.phase(75, "files");
                fileBackupService.restoreUploadsFrom(uploads);

                job.phase(90, "verify");
                sqliteBackupService.validateDump(sqliteBackupService.liveDatabase());
                job.succeed(archive, Files.size(archive));
                log.info("Restore completed from {}", archive.getFileName());
            } catch (BusinessException ex) {
                rollbackSafety(safetyDb, safetyUploads);
                job.fail(ex, message(ex));
                log.warn("Restore failed: {}", ex.getErrorKey());
            } catch (Exception ex) {
                rollbackSafety(safetyDb, safetyUploads);
                job.fail("backup.restore.failed", messageKey("backup.restore.failed"));
                log.warn("Restore failed: {}", ex.toString());
            } finally {
                gate.release();
                try {
                    BackupIo.deleteRecursively(paths.workDir());
                    BackupIo.deleteRecursively(paths.safetyDir());
                } catch (IOException ignored) {
                    // cleanup is best-effort after restore
                }
            }
        }
    }

    public Path destinationOf(BackupSettings settings) {
        if (settings.getDestinationPath() != null && !settings.getDestinationPath().isBlank()) {
            return Path.of(settings.getDestinationPath()).toAbsolutePath().normalize();
        }
        return paths.defaultDestination();
    }

    private Path resolveWritableDestination(BackupSettings settings) {
        Path primary = destinationOf(settings);
        if (BackupIo.writableDirectory(primary)) {
            return primary;
        }
        log.warn("Backup destination is not writable: {}", primary);
        if (settings.getFallbackPath() != null && !settings.getFallbackPath().isBlank()) {
            Path fallback = Path.of(settings.getFallbackPath()).toAbsolutePath().normalize();
            if (BackupIo.writableDirectory(fallback)) {
                log.warn("Using backup fallback destination");
                return fallback;
            }
        }
        throw new BusinessException("backup.destination.unavailable");
    }

    private String normalizeDestination(String raw) {
        Path path = Path.of(raw.trim()).toAbsolutePath().normalize();
        if (!BackupIo.writableDirectory(path)) {
            throw new BusinessException("backup.destination.unavailable");
        }
        return path.toString();
    }

    private void applyPassphrase(BackupSettings settings, String passphrase, String current) {
        if (passphrase.length() < 8) {
            throw new BusinessException("backup.passphrase.short");
        }
        byte[] dek;
        if (passphraseConfigured(settings)) {
            if (current == null || current.isBlank()) {
                throw new BusinessException("backup.passphrase.current.required");
            }
            dek = encryptionService.unwrap(
                    settings.getPassphraseSalt(),
                    settings.getPassphraseIterations(),
                    settings.getWrappedDek(),
                    current.toCharArray()
            );
        } else {
            dek = encryptionService.loadOrCreateMachineDek();
        }
        BackupEncryptionService.WrapResult wrap =
                encryptionService.wrap(dek, passphrase.toCharArray());
        encryptionService.storeMachineDek(dek);
        encryptionService.wipe(dek);
        settings.setPassphraseSalt(wrap.salt());
        settings.setPassphraseIterations(wrap.iterations());
        settings.setWrappedDek(wrap.wrappedDek());
    }

    private boolean passphraseConfigured(BackupSettings settings) {
        return settings.getWrappedDek() != null && !settings.getWrappedDek().isBlank();
    }

    private BackupSettings ensureSettings() {
        return settingsRepository.findAll().stream().findFirst().orElseGet(() -> {
            BackupSettings created = BackupSettings.builder()
                    .autoEnabled(true)
                    .frequency(BackupFrequency.DAILY)
                    .destinationPath(paths.defaultDestination().toString())
                    .retainDaily(7)
                    .retainWeekly(4)
                    .retainMonthly(12)
                    .nextScheduledAt(computeNext(BackupFrequency.DAILY, LocalDateTime.now()))
                    .updatedAt(LocalDateTime.now())
                    .build();
            return settingsRepository.save(created);
        });
    }

    private BackupRecord record(Long id) {
        return recordRepository.findById(id)
                .orElseThrow(() -> new BusinessException("backup.not.found"));
    }

    private void failRecord(BackupRecord record, BusinessException ex) {
        record.setStatus(BackupStatus.FAILED);
        record.setIntegrity(BackupIntegrity.FAILED);
        record.setErrorMessage(ex.getErrorKey());
        record.setFinishedAt(LocalDateTime.now());
        recordRepository.save(record);
    }

    private long estimateSize() {
        try {
            return Files.size(paths.databaseFile())
                    + BackupIo.directorySize(paths.uploadsRoot())
                    + 1_000_000L;
        } catch (IOException ex) {
            return 50_000_000L;
        }
    }

    private ObjectNode buildMetadata(Path dump, Path uploads, BackupType type) throws IOException {
        ObjectNode meta = objectMapper.createObjectNode();
        meta.put("createdAt", LocalDateTime.now().toString());
        meta.put("appVersion", APP_VERSION);
        meta.put("formatVersion", FORMAT_VERSION);
        meta.put("engine", sqliteBackupService.engineVersion());
        meta.put("type", type.name());
        ArrayNode files = meta.putArray("files");
        addFile(files, "database/dentaldesk.dump", dump);
        List<FileBackupService.FileDigest> uploadsDigest =
                fileBackupService.digestTree(uploads, "uploads");
        for (FileBackupService.FileDigest digest : uploadsDigest) {
            ObjectNode node = files.addObject();
            node.put("path", digest.path());
            node.put("sha256", digest.sha256());
            node.put("bytes", digest.bytes());
        }
        meta.put("attachmentCount", uploadsDigest.size());
        return meta;
    }

    private void addFile(ArrayNode files, String archivePath, Path path) throws IOException {
        ObjectNode node = files.addObject();
        node.put("path", archivePath);
        node.put("sha256", BackupIo.sha256(path));
        node.put("bytes", Files.size(path));
    }

    private byte[] zipWork(Path work) throws IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        try (ZipOutputStream zip = new ZipOutputStream(out);
             Stream<Path> walk = Files.walk(work)) {
            for (Path path : walk.filter(Files::isRegularFile).toList()) {
                String name = work.relativize(path).toString().replace('\\', '/');
                zip.putNextEntry(new ZipEntry(name));
                Files.copy(path, zip);
                zip.closeEntry();
            }
        }
        return out.toByteArray();
    }

    private void writeContainer(Path dest, byte[] header, byte[] ciphertext) throws IOException {
        Files.createDirectories(dest.getParent());
        byte[] all = new byte[MAGIC.length + 4 + header.length + ciphertext.length];
        System.arraycopy(MAGIC, 0, all, 0, MAGIC.length);
        ByteBuffer.wrap(all, MAGIC.length, 4).putInt(header.length);
        System.arraycopy(header, 0, all, MAGIC.length + 4, header.length);
        System.arraycopy(ciphertext, 0, all, MAGIC.length + 4 + header.length, ciphertext.length);
        Files.write(dest, all);
    }

    private OpenedArchive openArchive(Path archive, String passphrase) {
        try {
            byte[] all = Files.readAllBytes(archive);
            if (all.length < MAGIC.length + 4 || !Arrays.equals(Arrays.copyOf(all, MAGIC.length), MAGIC)) {
                throw new BusinessException("backup.archive.invalid");
            }
            int headerLen = ByteBuffer.wrap(all, MAGIC.length, 4).getInt();
            int headerStart = MAGIC.length + 4;
            if (headerLen <= 0 || headerStart + headerLen > all.length) {
                throw new BusinessException("backup.archive.invalid");
            }
            byte[] headerBytes = Arrays.copyOfRange(all, headerStart, headerStart + headerLen);
            JsonNode header = objectMapper.readTree(headerBytes);
            byte[] ciphertext = Arrays.copyOfRange(all, headerStart + headerLen, all.length);
            String expected = header.path("sha256").asText();
            if (!expected.equalsIgnoreCase(BackupIo.sha256(ciphertext))) {
                throw new BusinessException("backup.checksum.mismatch");
            }
            byte[] dek;
            if (passphrase != null && !passphrase.isBlank()) {
                dek = encryptionService.unwrap(
                        header.path("salt").asText(),
                        header.path("iterations").asInt(BackupCrypto.ITERATIONS),
                        header.path("wrappedDek").asText(),
                        passphrase.toCharArray()
                );
            } else {
                dek = encryptionService.loadOrCreateMachineDek();
            }
            byte[] iv = Base64.getDecoder().decode(header.path("iv").asText());
            byte[] zip;
            try {
                zip = encryptionService.decrypt(dek, iv, ciphertext);
            } catch (BusinessException ex) {
                throw new BusinessException("backup.passphrase.invalid");
            } finally {
                encryptionService.wipe(dek);
            }
            return new OpenedArchive(header, zip);
        } catch (BusinessException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new BusinessException("backup.archive.invalid");
        }
    }

    private void unzip(byte[] zipBytes, Path target) throws IOException {
        Files.createDirectories(target);
        try (ZipInputStream zip = new ZipInputStream(new java.io.ByteArrayInputStream(zipBytes))) {
            ZipEntry entry;
            while ((entry = zip.getNextEntry()) != null) {
                Path dest = target.resolve(entry.getName()).normalize();
                if (!dest.startsWith(target)) {
                    throw new BusinessException("backup.archive.invalid");
                }
                if (entry.isDirectory()) {
                    Files.createDirectories(dest);
                } else {
                    Files.createDirectories(dest.getParent());
                    Files.copy(zip, dest, StandardCopyOption.REPLACE_EXISTING);
                }
            }
        }
    }

    private void verifyMetadata(Path extracted, Path dump, Path uploads) throws IOException {
        Path metaFile = extracted.resolve("metadata.json");
        if (!Files.isRegularFile(metaFile)) {
            throw new BusinessException("backup.archive.invalid");
        }
        JsonNode meta = objectMapper.readTree(metaFile);
        if (meta.path("formatVersion").asInt() != FORMAT_VERSION) {
            throw new BusinessException("backup.format.unsupported");
        }
        String dumpHash = BackupIo.sha256(dump);
        boolean dumpOk = false;
        for (JsonNode file : meta.path("files")) {
            if ("database/dentaldesk.dump".equals(file.path("path").asText())) {
                dumpOk = dumpHash.equalsIgnoreCase(file.path("sha256").asText());
            }
        }
        if (!dumpOk) {
            throw new BusinessException("backup.checksum.mismatch");
        }
        for (FileBackupService.FileDigest digest : fileBackupService.digestTree(uploads, "uploads")) {
            boolean found = false;
            for (JsonNode file : meta.path("files")) {
                if (digest.path().equals(file.path("path").asText())
                        && digest.sha256().equalsIgnoreCase(file.path("sha256").asText())) {
                    found = true;
                    break;
                }
            }
            if (!found) {
                throw new BusinessException("backup.files.missing");
            }
        }
    }

    private BackupInspectDto toInspect(Path archive, OpenedArchive opened) {
        try {
            Path tmp = Files.createTempDirectory("dd-inspect");
            try {
                unzip(opened.zipBytes, tmp);
                JsonNode meta = objectMapper.readTree(tmp.resolve("metadata.json"));
                List<String> files = new ArrayList<>();
                meta.path("files").forEach(n -> files.add(n.path("path").asText()));
                return BackupInspectDto.builder()
                        .path(archive.toAbsolutePath().toString())
                        .fileName(archive.getFileName().toString())
                        .createdAt(LocalDateTime.parse(meta.path("createdAt").asText()))
                        .appVersion(meta.path("appVersion").asText())
                        .formatVersion(meta.path("formatVersion").asInt())
                        .databaseEngine(meta.path("engine").asText())
                        .sizeBytes(Files.size(archive))
                        .attachmentCount(meta.path("attachmentCount").asInt())
                        .encrypted(true)
                        .files(files)
                        .build();
            } finally {
                BackupIo.deleteRecursively(tmp);
            }
        } catch (BusinessException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new BusinessException("backup.inspect.failed");
        }
    }

    private Path requireExistingFile(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new BusinessException("backup.path.required");
        }
        Path path = Path.of(raw).toAbsolutePath().normalize();
        if (!Files.isRegularFile(path)) {
            throw new BusinessException("backup.file.missing");
        }
        return path;
    }

    private String uniqueName(Path destination, LocalDateTime when) {
        String base = "DentalDesk_Backup_" + FILE_STAMP.format(when) + ".zip";
        Path candidate = destination.resolve(base);
        int i = 2;
        while (Files.exists(candidate)) {
            candidate = destination.resolve(
                    "DentalDesk_Backup_" + FILE_STAMP.format(when) + "_" + i + ".zip");
            i++;
        }
        return candidate.getFileName().toString();
    }

    private void applyRetention(BackupSettings settings, Long keepId) {
        List<BackupRecord> success = recordRepository
                .findByTypeAndStatusOrderByCreatedAtAsc(BackupType.AUTOMATIC, BackupStatus.SUCCESS);
        Map<BackupFrequency, Integer> limits = Map.of(
                BackupFrequency.DAILY, settings.getRetainDaily(),
                BackupFrequency.WEEKLY, settings.getRetainWeekly(),
                BackupFrequency.MONTHLY, settings.getRetainMonthly()
        );
        Map<BackupFrequency, List<BackupRecord>> groups = new EnumMap<>(BackupFrequency.class);
        for (BackupRecord record : success) {
            BackupFrequency kind = record.getScheduleKind() == null
                    ? BackupFrequency.DAILY
                    : record.getScheduleKind();
            groups.computeIfAbsent(kind, k -> new ArrayList<>()).add(record);
        }
        for (var entry : groups.entrySet()) {
            int limit = limits.getOrDefault(entry.getKey(), 7);
            List<BackupRecord> list = entry.getValue();
            int extra = list.size() - limit;
            for (int i = 0; extra > 0 && i < list.size(); i++) {
                BackupRecord record = list.get(i);
                if (Objects.equals(record.getId(), keepId)) {
                    continue;
                }
                try {
                    Files.deleteIfExists(Path.of(record.getFilePath()));
                } catch (IOException ignored) {
                    continue;
                }
                recordRepository.delete(record);
                extra--;
            }
        }
    }

    private void rollbackSafety(Path safetyDb, Path safetyUploads) {
        try {
            if (safetyDb != null && Files.exists(safetyDb)) {
                entityManager.clear();
                sqliteBackupService.restoreFrom(safetyDb);
            }
            if (safetyUploads != null && Files.exists(safetyUploads)) {
                fileBackupService.restoreUploadsFrom(safetyUploads);
            }
        } catch (Exception ex) {
            log.error("Safety rollback failed after a restore error");
        }
    }

    private LocalDateTime computeNext(BackupFrequency frequency, LocalDateTime from) {
        return switch (frequency) {
            case DAILY -> from.plus(Duration.ofDays(1));
            case WEEKLY -> from.plus(Duration.ofDays(7));
            case MONTHLY -> from.plusDays(30);
        };
    }

    private boolean isStale(LocalDateTime last, BackupFrequency frequency) {
        if (last == null) {
            return true;
        }
        Duration max = switch (frequency) {
            case DAILY -> Duration.ofHours(36);
            case WEEKLY -> Duration.ofDays(8);
            case MONTHLY -> Duration.ofDays(35);
        };
        return last.isBefore(LocalDateTime.now().minus(max));
    }

    private BackupSettingsDto toDto(BackupSettings settings) {
        return BackupSettingsDto.builder()
                .autoEnabled(settings.isAutoEnabled())
                .frequency(settings.getFrequency())
                .destinationPath(destinationOf(settings).toString())
                .fallbackPath(settings.getFallbackPath())
                .retainDaily(settings.getRetainDaily())
                .retainWeekly(settings.getRetainWeekly())
                .retainMonthly(settings.getRetainMonthly())
                .passphraseConfigured(passphraseConfigured(settings))
                .nextScheduledAt(settings.getNextScheduledAt())
                .build();
    }

    private BackupRecordDto toDto(BackupRecord record) {
        return BackupRecordDto.builder()
                .id(record.getId())
                .fileName(record.getFileName())
                .filePath(record.getFilePath())
                .type(record.getType())
                .status(record.getStatus())
                .integrity(record.getIntegrity())
                .scheduleKind(record.getScheduleKind())
                .sizeBytes(record.getSizeBytes())
                .sha256(record.getSha256())
                .errorMessage(record.getErrorMessage())
                .createdAt(record.getCreatedAt())
                .finishedAt(record.getFinishedAt())
                .build();
    }

    private String message(BusinessException ex) {
        return messageKey(ex.getErrorKey());
    }

    private String messageKey(String key) {
        try {
            return messageSource.getMessage(key, null, Locale.forLanguageTag("fa"));
        } catch (Exception ex) {
            return key;
        }
    }

    private static final class OpenedArchive {
        final JsonNode header;
        final byte[] zipBytes;

        OpenedArchive(JsonNode header, byte[] zipBytes) {
            this.header = header;
            this.zipBytes = zipBytes;
        }

        void close() {
            Arrays.fill(zipBytes, (byte) 0);
        }
    }
}
