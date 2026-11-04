package ir.dentaldesk.dto.mapper;


import ir.dentaldesk.dto.DentalRecordCreateDto;
import ir.dentaldesk.dto.DentalRecordResponseDto;
import ir.dentaldesk.dto.DentalRecordUpdateDto;
import ir.dentaldesk.model.DentalRecord;
import org.mapstruct.*;

@Mapper(componentModel = "spring")
public interface DentalRecordMapper {

    DentalRecord toEntity(DentalRecordCreateDto dto);

    DentalRecordResponseDto toResponseDto(DentalRecord dentalRecord);

    @BeanMapping(nullValuePropertyMappingStrategy = NullValuePropertyMappingStrategy.IGNORE)
    void updateEntity(
            DentalRecordCreateDto dto,
            @MappingTarget DentalRecord dentalRecord
    );

    @BeanMapping(nullValuePropertyMappingStrategy = NullValuePropertyMappingStrategy.IGNORE)
    void updateEntity(
            DentalRecordUpdateDto dto,
            @MappingTarget DentalRecord dentalRecord
    );
}