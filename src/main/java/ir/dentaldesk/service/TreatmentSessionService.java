package ir.dentaldesk.service;

import ir.dentaldesk.dto.TreatmentSessionCreateDto;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionToothRequestDto;
import ir.dentaldesk.dto.TreatmentSessionToothResponseDto;
import ir.dentaldesk.dto.TreatmentSessionUpdateDto;
import ir.dentaldesk.dto.ToothImagesResponseDto;
import ir.dentaldesk.model.enumeration.ToothQuadrant;
import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

public interface TreatmentSessionService {

    TreatmentSessionResponseDto createSession(TreatmentSessionCreateDto dto);

    TreatmentSessionResponseDto updateSession(Long sessionId, TreatmentSessionUpdateDto dto);

    void deleteSession(Long sessionId);

    List<TreatmentSessionResponseDto> findByPatient(Long patientId);

    List<TreatmentSessionResponseDto> findByDentalRecord(Long dentalRecordId);

    /**
     * Cross-patient session search for the management page. Every
     * criterion is optional; {@code recordNumber} is digit-normalized,
     * {@code patientName} matches first/last name substrings, the
     * date window is inclusive on both ends.
     */
    List<TreatmentSessionResponseDto> search(
            LocalDate from,
            LocalDate to,
            String recordNumber,
            String patientName,
            TreatmentSessionStatus status
    );

    /**
     * All sessions of one calendar day in chronological order — the
     * dashboard's "today's sessions" section.
     */
    List<TreatmentSessionResponseDto> findByDay(LocalDate day);

    /**
     * Sweeps overdue reservations: sessions booked before their
     * appointment and still SCHEDULED after the grace window become
     * NO_SHOW. Sessions entered after the appointment stay as saved.
     *
     * @return the number of sessions swept.
     */
    int markOverdueReservationsAsNoShow();

    /**
     * One session with its treated teeth and their before/after
     * images.
     */
    TreatmentSessionResponseDto findById(Long sessionId);

    /**
     * Outstanding balance of a single treatment session
     * (session cost minus the paid amount).
     */
    BigDecimal calculateSessionDebt(Long sessionId);

    /*
     * ------------------------------------------------------------------
     * Treated teeth
     * ------------------------------------------------------------------
     */

    /**
     * Adds one or several teeth to a session in a single transaction.
     * Duplicate (quadrant, tooth-number) pairs inside the request or
     * already stored on the session are rejected. Financial fields are
     * never touched.
     */
    List<TreatmentSessionToothResponseDto> addTeeth(
            Long sessionId,
            List<TreatmentSessionToothRequestDto> teeth
    );

    /**
     * All teeth treated during one session, with their images grouped
     * by stage.
     */
    List<TreatmentSessionToothResponseDto> findTeeth(Long sessionId);

    /**
     * Updates only the description and notes of one tooth-treatment
     * entry; the tooth identity (quadrant, number) is immutable.
     */
    TreatmentSessionToothResponseDto updateTooth(
            Long sessionId,
            Long toothId,
            TreatmentSessionToothRequestDto dto
    );

    /**
     * Removes one tooth-treatment entry together with its image
     * metadata and physical files. Financial fields are never touched.
     */
    void deleteTooth(Long sessionId, Long toothId);

    /**
     * All images of one tooth of one session, grouped by stage. The
     * tooth must belong to the given session.
     */
    ToothImagesResponseDto findToothImages(Long sessionId, Long toothId);

    /**
     * Treatment history of one tooth of one patient: every entry where
     * this quadrant/tooth-number was treated, newest session first.
     */
    List<TreatmentSessionToothResponseDto> findToothHistory(
            Long patientId,
            ToothQuadrant quadrant,
            Integer toothNumber
    );
}
