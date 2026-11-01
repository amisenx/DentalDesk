package ir.dentaldesk.controller;

import ir.dentaldesk.dto.ClinicSettingRequestDto;
import ir.dentaldesk.dto.ClinicSettingResponseDto;
import ir.dentaldesk.dto.mapper.ClinicSettingMapper;
import ir.dentaldesk.service.ClinicSettingService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Optional;

@RestController
@RequestMapping("/api/clinic-settings")
@RequiredArgsConstructor
public class ClinicSettingController {

    private final ClinicSettingService clinicSettingService;
    private final ClinicSettingMapper clinicSettingMapper;

    @GetMapping
    public ResponseEntity<ClinicSettingResponseDto> getSetting() {

        Optional<ClinicSettingResponseDto> setting = clinicSettingService
                .getSetting()
                .map(clinicSettingMapper::toResponseDto);

        return ResponseEntity
                .of(setting);
    }

    @PostMapping
    public ResponseEntity<ClinicSettingResponseDto> save(
            @Valid @RequestBody ClinicSettingRequestDto dto) {

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(clinicSettingMapper.toResponseDto(
                        clinicSettingService.save(clinicSettingMapper.toEntity(dto))
                ));
    }

    @PutMapping
    public ResponseEntity<ClinicSettingResponseDto> update(
            @Valid @RequestBody ClinicSettingRequestDto dto) {

        return ResponseEntity.ok(
                clinicSettingMapper.toResponseDto(
                        clinicSettingService.update(clinicSettingMapper.toEntity(dto))
                ));
    }

    @DeleteMapping
    public ResponseEntity<Void> delete() {

        clinicSettingService.delete();

        return ResponseEntity
                .noContent()
                .build();
    }
}
