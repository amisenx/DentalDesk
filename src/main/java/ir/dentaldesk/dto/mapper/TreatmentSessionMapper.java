package ir.dentaldesk.dto.mapper;

import ir.dentaldesk.dto.TreatmentSessionCreateDto;
import ir.dentaldesk.dto.TreatmentSessionResponseDto;
import ir.dentaldesk.dto.TreatmentSessionUpdateDto;
import ir.dentaldesk.model.TreatmentSession;
import org.mapstruct.*;

/**
 * Flat session mapping. The nested treated-teeth structure is
 * assembled by {@code TreatmentSessionServiceImpl}, which groups each
 * tooth's images by stage.
 */
@Mapper(componentModel = "spring")
public interface TreatmentSessionMapper {

    TreatmentSession toEntity(TreatmentSessionCreateDto dto);

    @Mapping(source = "dentalRecord.id", target = "dentalRecordId")
    @Mapping(source = "dentalRecord.patient.id", target = "patientId")
    @Mapping(source = "dentalRecord.patient.fullName", target = "patientFullName")
    @Mapping(source = "dentalRecord.recordNumber", target = "recordNumber")
    @Mapping(target = "teeth", ignore = true)
    TreatmentSessionResponseDto toResponseDto(TreatmentSession session);

    @BeanMapping(nullValuePropertyMappingStrategy = NullValuePropertyMappingStrategy.IGNORE)
    void updateEntity(
            TreatmentSessionUpdateDto dto,
            @MappingTarget TreatmentSession session
    );
}
