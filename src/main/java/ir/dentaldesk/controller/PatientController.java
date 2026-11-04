package ir.dentaldesk.controller;

import ir.dentaldesk.dto.DebtorListDto;
import ir.dentaldesk.dto.PatientRegistrationDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.PatientUpdateDto;
import ir.dentaldesk.service.PatientService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;


@RestController
@RequestMapping("/api/patients")
@RequiredArgsConstructor
public class PatientController {


    private final PatientService patientService;


    @PostMapping
    public ResponseEntity<PatientResponseDto> save(@Valid @RequestBody PatientRegistrationDto dto) {

        PatientResponseDto response =
                patientService.save(dto);

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(response);
    }


    @PutMapping("/{id}")
    public ResponseEntity<PatientResponseDto> update(@PathVariable Long id, @Valid @RequestBody PatientUpdateDto dto) {

        dto.setPatientId(id);

        PatientResponseDto response =
                patientService.update(dto);


        return ResponseEntity.ok(response);
    }


    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {

        patientService.delete(id);

        return ResponseEntity
                .noContent()
                .build();
    }


    @GetMapping("/{id}")
    public ResponseEntity<PatientResponseDto> findById(@PathVariable Long id) {

        PatientResponseDto response =
                patientService.findById(id);


        return ResponseEntity.ok(response);
    }


    @GetMapping
    public ResponseEntity<Page<PatientResponseDto>> findAll(Pageable pageable) {

        Page<PatientResponseDto> response =
                patientService.findAll(pageable);


        return ResponseEntity.ok(response);
    }


    @GetMapping("/search")
    public ResponseEntity<Page<PatientResponseDto>> search(
            @RequestParam String keyword,
            @RequestParam(required = false) String field,
            Pageable pageable) {

        Page<PatientResponseDto> response =
                patientService.search(
                        keyword,
                        field,
                        pageable
                );


        return ResponseEntity.ok(response);
    }


    @GetMapping("/record")
    public ResponseEntity<PatientResponseDto> findByRecordNumber(@RequestParam String recordNumber) {

        PatientResponseDto response =
                patientService.findByRecordNumber(
                        recordNumber
                );


        return ResponseEntity.ok(response);
    }


    @GetMapping("/{id}/exists")
    public ResponseEntity<Boolean> exists(@PathVariable Long id) {

        return ResponseEntity.ok(
                patientService.exists(id)
        );
    }

    /**
     * Patients with an outstanding balance — feeds the «debtors only»
     * filter of the patient directory (patient-management data, not a
     * downloadable report).
     */
    @GetMapping("/debtors")
    public ResponseEntity<DebtorListDto> debtors() {

        return ResponseEntity.ok(
                patientService.findDebtors()
        );
    }

}