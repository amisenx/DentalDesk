package ir.dentaldesk.dto.mapper;

import ir.dentaldesk.dto.ClinicSettingRequestDto;
import ir.dentaldesk.dto.ClinicSettingResponseDto;
import ir.dentaldesk.model.ClinicSetting;
import org.mapstruct.*;

@Mapper(componentModel = "spring")
public interface ClinicSettingMapper {

    ClinicSetting toEntity(ClinicSettingRequestDto dto);

    ClinicSettingResponseDto toResponseDto(ClinicSetting clinicSetting);

    @BeanMapping(nullValuePropertyMappingStrategy = NullValuePropertyMappingStrategy.IGNORE)
    void updateEntity(
            ClinicSettingRequestDto dto,
            @MappingTarget ClinicSetting clinicSetting
    );
}
