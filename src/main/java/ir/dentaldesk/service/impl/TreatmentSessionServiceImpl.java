package ir.dentaldesk.service.impl;

import ir.dentaldesk.dto.AttachmentResponseDto;import ir.dentaldesk.dto.TreatmentSessionCreateDto;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionToothRequestDto;
import ir.dentaldesk.dto.TreatmentSessionToothResponseDto;
import ir.dentaldesk.dto.TreatmentSessionUpdateDto;
import ir.dentaldesk.dto.ToothImagesResponseDto;
import ir.dentaldesk.dto.mapper.AttachmentMapper;
import ir.dentaldesk.dto.mapper.TreatmentSessionMapper;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.Attachment;
import ir.dentaldesk.model.DentalRecord;
import ir.dentaldesk.model.Patient;
import ir.dentaldesk.model.TreatmentSession;
import ir.dentaldesk.model.TreatmentSessionTooth;
import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import ir.dentaldesk.model.enumeration.ToothQuadrant;
import ir.dentaldesk.repository.DentalRecordRepository;
import ir.dentaldesk.repository.PatientRepository;
import ir.dentaldesk.repository.TreatmentSessionRepository;
import ir.dentaldesk.repository.TreatmentSessionToothRepository;
import ir.dentaldesk.service.TreatmentSessionService;
import ir.dentaldesk.storage.AttachmentFileStore;
import ir.dentaldesk.util.PersianDigits;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class TreatmentSessionServiceImpl implements TreatmentSessionService {

    /**
     * Courtesy window a reserved session keeps after its scheduled
     * time before the sweep may mark it NO_SHOW — a 10:00
     * reservation is swept at 10:30, not 10:01.
     */
    public static final Duration NO_SHOW_GRACE = Duration.ofMinutes(30);

    private final TreatmentSessionRepository treatmentSessionRepository;
    private final TreatmentSessionToothRepository toothRepository;
    private final DentalRecordRepository dentalRecordRepository;
    private final PatientRepository patientRepository;
    private final TreatmentSessionMapper treatmentSessionMapper;
    private final AttachmentMapper attachmentMapper;
    private final AttachmentFileStore fileStore;

    @Override
    @Transactional
    public TreatmentSessionResponseDto createSession(TreatmentSessionCreateDto dto) {

        Patient patient = patientRepository
                .findByIdAndIsDeletedFalse(dto.getPatientId())
                .orElseThrow(() -> new BusinessException("patient.not.found"));

        DentalRecord dentalRecord = dentalRecordRepository
                .findByPatientId(patient.getId())
                .orElseThrow(() -> new BusinessException("dental.record.not.found"));

        // A new session is a reservation: its date AND time must be
        // strictly in the future — a past date, a past time today, or
        // the current moment are all rejected.
        if (dto.getTreatmentDate() == null
                || !dto.getTreatmentDate().isAfter(LocalDateTime.now())) {
            throw new BusinessException("treatment.session.date.past");
        }

        TreatmentSession session = treatmentSessionMapper.toEntity(dto);
        session.setDentalRecord(dentalRecord);
        session.setSessionNumber(resolveSessionNumber(
                dto.getSessionNumber(),
                dentalRecord.getId()
        ));

        if (session.getPaidAmount() == null) {
            session.setPaidAmount(BigDecimal.ZERO);
        }

        TreatmentSession savedSession =
                treatmentSessionRepository.save(session);

        recalculateRecordTotals(dentalRecord);

        return toDto(savedSession);
    }

    @Override
    @Transactional
    public TreatmentSessionResponseDto updateSession(Long sessionId, TreatmentSessionUpdateDto dto) {

        TreatmentSession session = findSession(sessionId);

        treatmentSessionMapper.updateEntity(dto, session);

        // Consistent with creation: while the session is still a
        // SCHEDULED reservation, its date+time must stay in the future.
        // Once it is a recorded visit (any other status), the actual
        // visit time — possibly in the past — may be entered freely.
        if (session.getStatus() == TreatmentSessionStatus.SCHEDULED
                && session.getTreatmentDate() != null
                && !session.getTreatmentDate().isAfter(LocalDateTime.now())) {
            throw new BusinessException("treatment.session.date.past");
        }

        TreatmentSession savedSession =
                treatmentSessionRepository.save(session);

        recalculateRecordTotals(session.getDentalRecord());

        return toDto(savedSession);
    }

    @Override
    @Transactional
    public void deleteSession(Long sessionId) {

        TreatmentSession session = findSession(sessionId);

        // Soft delete: the row, its teeth and its image metadata (and
        // the physical files) all stay in place for potential recovery;
        // the session simply disappears from every list, search and
        // report. Only the financial aggregates are recomputed.
        session.setIsDeleted(true);
        treatmentSessionRepository.save(session);

        recalculateRecordTotals(session.getDentalRecord());
    }

    @Override
    @Transactional(readOnly = true)
    public List<TreatmentSessionResponseDto> findByPatient(Long patientId) {

        if (!patientRepository.existsByIdAndIsDeletedFalse(patientId)) {
            throw new BusinessException("patient.not.found");
        }

        return treatmentSessionRepository
                .findByDentalRecordPatientIdAndIsDeletedFalseOrderByTreatmentDateDesc(patientId)
                .stream()
                // Defensive: skip null rows (e.g. NULL-id rows produced by a
                // ddl-auto=create schema on SQLite) instead of NPE-ing in toDto.
                .filter(Objects::nonNull)
                .map(this::toDto)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public List<TreatmentSessionResponseDto> findByDentalRecord(Long dentalRecordId) {

        return treatmentSessionRepository
                .findByDentalRecordIdAndIsDeletedFalseOrderBySessionNumberAsc(dentalRecordId)
                .stream()
                .filter(Objects::nonNull)
                .map(this::toDto)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public List<TreatmentSessionResponseDto> search(
            LocalDate from,
            LocalDate to,
            String recordNumber,
            String patientName,
            TreatmentSessionStatus status
    ) {

        LocalDateTime fromTime = from != null ? from.atStartOfDay() : null;
        LocalDateTime toTime = to != null ? to.atTime(LocalTime.MAX) : null;

        String normalizedRecordNumber = null;
        if (recordNumber != null && !recordNumber.isBlank()) {
            normalizedRecordNumber =
                    PersianDigits.toEnglish(recordNumber).trim();
        }

        String name = null;
        if (patientName != null && !patientName.isBlank()) {
            name = patientName.trim();
        }

        return treatmentSessionRepository
                .search(fromTime, toTime, normalizedRecordNumber, name, status)
                .stream()
                .filter(Objects::nonNull)
                .map(this::toDto)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public List<TreatmentSessionResponseDto> findByDay(LocalDate day) {

        return treatmentSessionRepository
                .search(
                        day.atStartOfDay(),
                        day.atTime(LocalTime.MAX),
                        null,
                        null,
                        null
                )
                .stream()
                // Skip null rows before sorting (the comparator would NPE on them).
                .filter(Objects::nonNull)
                // Chronological order — the daily plan reads top-down.
                .sorted(Comparator.comparing(
                        TreatmentSession::getTreatmentDate,
                        Comparator.nullsLast(Comparator.naturalOrder())
                ))
                .map(this::toDto)
                .toList();
    }

    /**
     * Sessions still marked SCHEDULED whose reserved time passed more
     * than {@link #NO_SHOW_GRACE} ago become NO_SHOW — the clinic
     * gets a 30-minute courtesy window (a 10:00 reservation is
     * swept at 10:30, not 10:01). Completed, cancelled, in-progress
     * or otherwise manually set sessions keep their status — this
     * only catches reservations nobody closed.
     *
     * @return the number of sessions swept.
     */
    @Override
    @Transactional
    public int markOverdueReservationsAsNoShow() {

        LocalDateTime graceDeadline = LocalDateTime.now().minus(NO_SHOW_GRACE);

        List<TreatmentSession> overdue =
                treatmentSessionRepository.findByStatusAndTreatmentDateBefore(
                        TreatmentSessionStatus.SCHEDULED,
                        graceDeadline
                );

        for (TreatmentSession session : overdue) {
            session.setStatus(TreatmentSessionStatus.NO_SHOW);
            treatmentSessionRepository.save(session);
        }

        return overdue.size();
    }

    @Override
    @Transactional(readOnly = true)
    public TreatmentSessionResponseDto findById(Long sessionId) {
        return toDto(findSession(sessionId));
    }

    @Override
    @Transactional(readOnly = true)
    public BigDecimal calculateSessionDebt(Long sessionId) {

        TreatmentSession session = findSession(sessionId);

        return sessionCost(session).subtract(paidAmount(session))
                .max(BigDecimal.ZERO);
    }

    /*
     * ------------------------------------------------------------------
     * Treated teeth
     * ------------------------------------------------------------------
     */

    @Override
    @Transactional
    public List<TreatmentSessionToothResponseDto> addTeeth(
            Long sessionId,
            List<TreatmentSessionToothRequestDto> teeth
    ) {

        TreatmentSession session = findSession(sessionId);

        if (teeth == null || teeth.isEmpty()) {
            throw new BusinessException("tooth.list.required");
        }

        // Validate the whole request first: nothing may be written
        // before every entry has passed validation, so a rejected
        // request can never leave partial teeth behind.
        Set<String> seenInRequest = new HashSet<>();

        for (TreatmentSessionToothRequestDto dto : teeth) {

            validateTooth(dto);

            String key = dto.getQuadrant() + "#" + dto.getToothNumber();
            if (!seenInRequest.add(key)) {
                throw new BusinessException("tooth.duplicate");
            }

            if (toothRepository.existsByTreatmentSessionIdAndQuadrantAndToothNumber(
                    sessionId, dto.getQuadrant(), dto.getToothNumber())) {
                throw new BusinessException("tooth.duplicate");
            }
        }

        for (TreatmentSessionToothRequestDto dto : teeth) {

            TreatmentSessionTooth tooth = new TreatmentSessionTooth();
            tooth.setTreatmentSession(session);
            tooth.setQuadrant(dto.getQuadrant());
            tooth.setToothNumber(dto.getToothNumber());
            tooth.setToothTreatmentDescription(dto.getToothTreatmentDescription());
            tooth.setToothNotes(dto.getToothNotes());

            // Keep both sides of the bidirectional relation in sync.
            if (session.getTeeth() != null) {
                session.getTeeth().add(tooth);
            }

            toothRepository.save(tooth);
        }

        // Teeth never influence session or record financials.

        return findTeeth(sessionId);
    }

    @Override
    @Transactional(readOnly = true)
    public List<TreatmentSessionToothResponseDto> findTeeth(Long sessionId) {

        TreatmentSession session = findSession(sessionId);

        return toothRepository
                .findByTreatmentSessionIdOrderByIdAsc(sessionId)
                .stream()
                .map(tooth -> toToothDto(tooth, session))
                .toList();
    }

    @Override
    @Transactional
    public TreatmentSessionToothResponseDto updateTooth(
            Long sessionId,
            Long toothId,
            TreatmentSessionToothRequestDto dto
    ) {

        TreatmentSession session = findSession(sessionId);
        TreatmentSessionTooth tooth = findToothOfSession(sessionId, toothId);

        // The tooth identity is immutable: a request naming a different
        // quadrant/number than the stored entry is a client bug and is
        // rejected rather than silently applied.
        if (dto.getQuadrant() != tooth.getQuadrant()
                || !dto.getToothNumber().equals(tooth.getToothNumber())) {
            throw new BusinessException("tooth.mismatch");
        }

        tooth.setToothTreatmentDescription(dto.getToothTreatmentDescription());
        tooth.setToothNotes(dto.getToothNotes());
        toothRepository.save(tooth);

        return toToothDto(tooth, session);
    }

    @Override
    @Transactional
    public void deleteTooth(Long sessionId, Long toothId) {

        TreatmentSession session = findSession(sessionId);
        TreatmentSessionTooth tooth = findToothOfSession(sessionId, toothId);

        List<String> imageFiles = tooth.getAttachments() == null
                ? List.of()
                : tooth.getAttachments().stream()
                        .map(Attachment::getFilePath)
                        .toList();

        // Detach from the session first: orphanRemoval schedules the
        // tooth delete (with its image metadata) and keeps the
        // in-memory collection consistent with the database.
        if (session.getTeeth() != null) {
            session.getTeeth().remove(tooth);
        }

        toothRepository.delete(tooth);

        imageFiles.forEach(fileStore::deleteQuietly);
    }

    @Override
    @Transactional(readOnly = true)
    public ToothImagesResponseDto findToothImages(Long sessionId, Long toothId) {

        findSession(sessionId);
        findToothOfSession(sessionId, toothId);

        return groupImages(
                toothId,
                toothRepository.findByTreatmentSessionIdOrderByIdAsc(sessionId)
        );
    }

    @Override
    @Transactional(readOnly = true)
    public List<TreatmentSessionToothResponseDto> findToothHistory(
            Long patientId,
            ToothQuadrant quadrant,
            Integer toothNumber
    ) {

        if (!patientRepository.existsByIdAndIsDeletedFalse(patientId)) {
            throw new BusinessException("patient.not.found");
        }

        if (quadrant == null) {
            throw new BusinessException("tooth.quadrant.required");
        }

        if (toothNumber == null || toothNumber < 1 || toothNumber > 8) {
            throw new BusinessException("tooth.number.invalid");
        }

        return toothRepository
                .findToothHistory(patientId, quadrant, toothNumber)
                .stream()
                .map(tooth -> toToothDto(tooth, tooth.getTreatmentSession()))
                .toList();
    }

    /*
     * ------------------------------------------------------------------
     * Helpers
     * ------------------------------------------------------------------
     */

    private void validateTooth(TreatmentSessionToothRequestDto dto) {

        if (dto.getQuadrant() == null) {
            throw new BusinessException("tooth.quadrant.required");
        }

        if (dto.getToothNumber() == null
                || dto.getToothNumber() < 1
                || dto.getToothNumber() > 8) {
            throw new BusinessException("tooth.number.invalid");
        }
    }

    private TreatmentSessionTooth findToothOfSession(Long sessionId, Long toothId) {

        return toothRepository
                .findByIdAndTreatmentSessionId(toothId, sessionId)
                .orElseThrow(() -> new BusinessException("tooth.not.found"));
    }

    private ToothImagesResponseDto groupImages(
            Long toothId,
            List<TreatmentSessionTooth> teeth
    ) {

        List<AttachmentResponseDto> before = new ArrayList<>();
        List<AttachmentResponseDto> after = new ArrayList<>();

        teeth.stream()
                .filter(tooth -> tooth.getId().equals(toothId))
                .findFirst()
                .ifPresent(tooth -> groupInto(tooth, before, after));

        return ToothImagesResponseDto.builder()
                .toothId(toothId)
                .beforeImages(before)
                .afterImages(after)
                .build();
    }

    private void groupInto(
            TreatmentSessionTooth tooth,
            List<AttachmentResponseDto> before,
            List<AttachmentResponseDto> after
    ) {

        if (tooth.getAttachments() == null) {
            return;
        }

        List<Attachment> images = new ArrayList<>(tooth.getAttachments());
        images.sort(Comparator.comparing(
                Attachment::getUploadedAt,
                Comparator.nullsLast(Comparator.naturalOrder())
        ));

        for (Attachment image : images) {
            if (image.getStage() == ToothImageStage.BEFORE) {
                before.add(attachmentMapper.toResponseDto(image));
            } else if (image.getStage() == ToothImageStage.AFTER) {
                after.add(attachmentMapper.toResponseDto(image));
            }
        }
    }

    /**
     * Assembles the full session payload: flat fields plus every
     * treated tooth with its images grouped by stage.
     */
    private TreatmentSessionResponseDto toDto(TreatmentSession session) {

        if (session == null) {
            // Can happen when a row has a NULL id (broken ddl-auto=create
            // schema on SQLite): Hibernate materializes it as a null entity.
            return null;
        }

        TreatmentSessionResponseDto dto =
                treatmentSessionMapper.toResponseDto(session);

        List<TreatmentSessionTooth> teeth = session.getTeeth() != null
                ? new ArrayList<>(session.getTeeth())
                : new ArrayList<>();

        teeth.sort(Comparator.comparing(
                TreatmentSessionTooth::getId,
                Comparator.nullsLast(Comparator.naturalOrder())
        ));

        dto.setTeeth(teeth.stream()
                .map(tooth -> toToothDto(tooth, session))
                .toList());

        return dto;
    }

    private TreatmentSessionToothResponseDto toToothDto(
            TreatmentSessionTooth tooth,
            TreatmentSession session
    ) {

        List<AttachmentResponseDto> before = new ArrayList<>();
        List<AttachmentResponseDto> after = new ArrayList<>();
        groupInto(tooth, before, after);

        return TreatmentSessionToothResponseDto.builder()
                .id(tooth.getId())
                .quadrant(tooth.getQuadrant())
                .toothNumber(tooth.getToothNumber())
                .toothTreatmentDescription(tooth.getToothTreatmentDescription())
                .toothNotes(tooth.getToothNotes())
                .beforeImages(before)
                .afterImages(after)
                .sessionId(session.getId())
                .sessionNumber(session.getSessionNumber())
                .sessionDate(session.getTreatmentDate())
                .createdAt(tooth.getCreatedAt())
                .updatedAt(tooth.getUpdatedAt())
                .build();
    }

    /**
     * Uses the given session number or generates the next sequential
     * number inside the dental record.
     */
    private Integer resolveSessionNumber(Integer requestedSessionNumber, Long dentalRecordId) {

        if (requestedSessionNumber == null) {
            return treatmentSessionRepository
                    .findMaxSessionNumber(dentalRecordId) + 1;
        }

        return requestedSessionNumber;
    }

    /**
     * Keeps the financial aggregates of the dental record in sync with
     * its treatment sessions after every create/update/delete. Tooth
     * changes never call this — teeth carry no money.
     */
    private void recalculateRecordTotals(DentalRecord dentalRecord) {

        if (dentalRecord == null || dentalRecord.getId() == null) {
            return;
        }

        List<TreatmentSession> sessions = treatmentSessionRepository
                .findByDentalRecordIdAndIsDeletedFalseOrderBySessionNumberAsc(dentalRecord.getId());

        // Defensive: a null entry must never break the aggregates
        // (NPE in sessionCost/paidAmount), whatever the data path.
        BigDecimal totalCost = sessions.stream()
                .filter(Objects::nonNull)
                .map(this::sessionCost)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        BigDecimal totalPaid = sessions.stream()
                .filter(Objects::nonNull)
                .map(this::paidAmount)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        dentalRecord.setTotalCost(totalCost);
        dentalRecord.setTotalPaid(totalPaid);
        dentalRecord.setTotalDebt(
                totalCost.subtract(totalPaid).max(BigDecimal.ZERO)
        );

        dentalRecordRepository.save(dentalRecord);
    }

    private BigDecimal sessionCost(TreatmentSession session) {
        if (session == null || session.getSessionCost() == null) {
            return BigDecimal.ZERO;
        }
        return session.getSessionCost();
    }

    private BigDecimal paidAmount(TreatmentSession session) {
        if (session == null || session.getPaidAmount() == null) {
            return BigDecimal.ZERO;
        }
        return session.getPaidAmount();
    }

    private TreatmentSession findSession(Long sessionId) {

        return treatmentSessionRepository
                .findByIdAndIsDeletedFalse(sessionId)
                .orElseThrow(() -> new BusinessException("treatment.session.not.found"));
    }
}
