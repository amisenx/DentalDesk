package ir.dentaldesk.controller;

import ir.dentaldesk.dto.TreatmentSessionCreateDto;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionToothRequestDto;
import ir.dentaldesk.dto.TreatmentSessionToothResponseDto;
import ir.dentaldesk.dto.TreatmentSessionUpdateDto;
import ir.dentaldesk.dto.ToothImagesResponseDto;
import ir.dentaldesk.model.enumeration.ToothQuadrant;
import ir.dentaldesk.model.enumeration.TreatmentSessionStatus;
import ir.dentaldesk.service.TreatmentSessionService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/treatment-sessions")
@RequiredArgsConstructor
public class TreatmentSessionController {

    private final TreatmentSessionService treatmentSessionService;

    @PostMapping
    public ResponseEntity<TreatmentSessionResponseDto> create(
            @Valid @RequestBody TreatmentSessionCreateDto dto) {

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(treatmentSessionService.createSession(dto));
    }

    @PutMapping("/{id}")
    public ResponseEntity<TreatmentSessionResponseDto> update(
            @PathVariable Long id,
            @Valid @RequestBody TreatmentSessionUpdateDto dto) {

        return ResponseEntity.ok(
                treatmentSessionService.updateSession(id, dto)
        );
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        treatmentSessionService.deleteSession(id);

        return ResponseEntity
                .noContent()
                .build();
    }

    @GetMapping("/patient/{patientId}")
    public ResponseEntity<List<TreatmentSessionResponseDto>> findByPatient(
            @PathVariable Long patientId) {

        return ResponseEntity.ok(
                treatmentSessionService.findByPatient(patientId)
        );
    }

    @GetMapping("/record/{recordId}")
    public ResponseEntity<List<TreatmentSessionResponseDto>> findByRecord(
            @PathVariable Long recordId) {

        return ResponseEntity.ok(
                treatmentSessionService.findByDentalRecord(recordId)
        );
    }

    /**
     * Cross-patient session search for the management page. All
     * criteria are optional and combined; the record number is
     * digit-normalized, the patient name matches first/last name.
     */
    @GetMapping("/search")
    public ResponseEntity<List<TreatmentSessionResponseDto>> search(
            @RequestParam(required = false) LocalDate from,
            @RequestParam(required = false) LocalDate to,
            @RequestParam(required = false) String recordNumber,
            @RequestParam(required = false) String patientName,
            @RequestParam(required = false) TreatmentSessionStatus status
    ) {

        return ResponseEntity.ok(
                treatmentSessionService
                        .search(from, to, recordNumber, patientName, status)
        );
    }

    /**
     * All sessions of one calendar day, chronologically — the
     * dashboard's "today's sessions" section.
     */
    @GetMapping("/day/{date}")
    public ResponseEntity<List<TreatmentSessionResponseDto>> findByDay(
            @PathVariable LocalDate date) {

        return ResponseEntity.ok(
                treatmentSessionService.findByDay(date)
        );
    }

    @GetMapping("/{id}")
    public ResponseEntity<TreatmentSessionResponseDto> findById(@PathVariable Long id) {
        return ResponseEntity.ok(
                treatmentSessionService.findById(id)
        );
    }

    @GetMapping("/{id}/debt")
    public ResponseEntity<BigDecimal> findDebt(@PathVariable Long id) {
        return ResponseEntity.ok(
                treatmentSessionService.calculateSessionDebt(id)
        );
    }

    /*
     * ------------------------------------------------------------------
     * Treated teeth
     * ------------------------------------------------------------------
     */

    /**
     * Adds one or several teeth to a session in one request. The
     * element-level {@code @Valid} validates every tooth entry of the
     * list, not just the list wrapper.
     */
    @PostMapping("/{id}/teeth")
    public ResponseEntity<List<TreatmentSessionToothResponseDto>> addTeeth(
            @PathVariable Long id,
            @RequestBody List<@Valid TreatmentSessionToothRequestDto> teeth) {

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(treatmentSessionService.addTeeth(id, teeth));
    }

    @GetMapping("/{id}/teeth")
    public ResponseEntity<List<TreatmentSessionToothResponseDto>> findTeeth(
            @PathVariable Long id) {

        return ResponseEntity.ok(
                treatmentSessionService.findTeeth(id)
        );
    }

    @PutMapping("/{id}/teeth/{toothId}")
    public ResponseEntity<TreatmentSessionToothResponseDto> updateTooth(
            @PathVariable Long id,
            @PathVariable Long toothId,
            @Valid @RequestBody TreatmentSessionToothRequestDto dto) {

        return ResponseEntity.ok(
                treatmentSessionService.updateTooth(id, toothId, dto)
        );
    }

    @DeleteMapping("/{id}/teeth/{toothId}")
    public ResponseEntity<Void> deleteTooth(
            @PathVariable Long id,
            @PathVariable Long toothId) {

        treatmentSessionService.deleteTooth(id, toothId);

        return ResponseEntity
                .noContent()
                .build();
    }

    @GetMapping("/{id}/teeth/{toothId}/images")
    public ResponseEntity<ToothImagesResponseDto> findToothImages(
            @PathVariable Long id,
            @PathVariable Long toothId) {

        return ResponseEntity.ok(
                treatmentSessionService.findToothImages(id, toothId)
        );
    }

    /**
     * Treatment history of one tooth of one patient.
     */
    @GetMapping("/tooth-history")
    public ResponseEntity<List<TreatmentSessionToothResponseDto>> findToothHistory(
            @RequestParam Long patientId,
            @RequestParam ToothQuadrant quadrant,
            @RequestParam Integer toothNumber) {

        return ResponseEntity.ok(
                treatmentSessionService.findToothHistory(patientId, quadrant, toothNumber)
        );
    }
}
