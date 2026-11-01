package ir.dentaldesk.dto.mapper;


import ir.dentaldesk.dto.PatientCreateDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.dto.PatientUpdateFieldsDto;
import ir.dentaldesk.model.Patient;
import org.mapstruct.*;

@Mapper(componentModel = "spring")
public interface PatientMapper {

    Patient toEntity(PatientCreateDto dto);

    PatientResponseDto toResponseDto(Patient patient);

    @BeanMapping(nullValuePropertyMappingStrategy = NullValuePropertyMappingStrategy.IGNORE)
    void updateEntity(
            PatientUpdateFieldsDto dto,
            @MappingTarget Patient patient
    );

    @AfterMapping
    default void setFullName(
            Patient patient,
            @MappingTarget PatientResponseDto dto
    ) {
        dto.setFullName(patient.getFullName());
    }
}