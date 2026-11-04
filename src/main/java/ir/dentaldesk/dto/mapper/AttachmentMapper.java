package ir.dentaldesk.dto.mapper;

import ir.dentaldesk.dto.AttachmentResponseDto;
import ir.dentaldesk.model.Attachment;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;

@Mapper(componentModel = "spring")
public interface AttachmentMapper {

    @Mapping(source = "treatmentSessionTooth.id", target = "toothId")
    @Mapping(source = "treatmentSessionTooth.treatmentSession.id", target = "sessionId")
    AttachmentResponseDto toResponseDto(Attachment attachment);
}
