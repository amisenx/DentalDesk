package ir.dentaldesk.exception;

import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.slf4j.MDC;
import org.springframework.context.MessageSource;
import org.springframework.context.NoSuchMessageException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.HandlerMethodValidationException;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.multipart.support.MissingServletRequestPartException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

import java.util.List;
import java.util.Locale;

@RestControllerAdvice
@RequiredArgsConstructor
@Slf4j
public class GlobalExceptionHandler {

    private final MessageSource messageSource;

    @ExceptionHandler(BusinessException.class)
    public ResponseEntity<ExceptionResponse> handleBusinessException(
            BusinessException ex,
            HttpServletRequest request,
            Locale locale
    ) {

        ExceptionResponse response = new ExceptionResponse(
                ex.getErrorKey(),
                resolveMessage(ex.getErrorKey(), ex.getArgs(), locale),
                HttpStatus.BAD_REQUEST.value(),
                request.getRequestURI(),
                System.currentTimeMillis(),
                getTraceId()
        );

        return ResponseEntity
                .status(HttpStatus.BAD_REQUEST)
                .body(response);
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ExceptionResponse> handleValidationException(
            MethodArgumentNotValidException ex,
            HttpServletRequest request,
            Locale locale
    ) {

        List<String> errors = ex.getBindingResult()
                .getFieldErrors()
                .stream()
                .map(fieldError ->
                        messageSource.getMessage(fieldError, locale))
                .toList();

        ExceptionResponse response = new ExceptionResponse(
                "validation.error",
                String.join(", ", errors),
                HttpStatus.BAD_REQUEST.value(),
                request.getRequestURI(),
                System.currentTimeMillis(),
                getTraceId()
        );

        return ResponseEntity.badRequest().body(response);
    }

    /**
     * Method-level validation — raised for constraint annotations on
     * handler parameters themselves (e.g. the elements of a
     * {@code List<@Valid ToothRequestDto>} body).
     */
    @ExceptionHandler(HandlerMethodValidationException.class)
    public ResponseEntity<ExceptionResponse> handleMethodValidation(
            HandlerMethodValidationException ex,
            HttpServletRequest request,
            Locale locale
    ) {

        List<String> errors = ex.getAllErrors()
                .stream()
                .map(error -> {
                    try {
                        return messageSource.getMessage(error, locale);
                    } catch (Exception any) {
                        return error.getDefaultMessage();
                    }
                })
                .toList();

        ExceptionResponse response = new ExceptionResponse(
                "validation.error",
                String.join(", ", errors),
                HttpStatus.BAD_REQUEST.value(),
                request.getRequestURI(),
                System.currentTimeMillis(),
                getTraceId()
        );

        return ResponseEntity.badRequest().body(response);
    }

    /**
     * The request body could not be read: malformed JSON or an
     * invalid enum value (e.g. an unknown session status).
     */
    @ExceptionHandler(org.springframework.http.converter.HttpMessageNotReadableException.class)
    public ResponseEntity<ExceptionResponse> handleUnreadableBody(
            HttpServletRequest request,
            Locale locale
    ) {

        return build(
                "request.body.invalid",
                HttpStatus.BAD_REQUEST,
                request,
                locale
        );
    }

    /**
     * A file upload exceeded the configured multipart size limit.
     */
    @ExceptionHandler(MaxUploadSizeExceededException.class)
    public ResponseEntity<ExceptionResponse> handleMaxUploadSize(
            HttpServletRequest request,
            Locale locale
    ) {

        return build(
                "attachment.file.too.large",
                HttpStatus.PAYLOAD_TOO_LARGE,
                request,
                locale
        );
    }

    /**
     * A required multipart part (e.g. the "file" field) is missing.
     */
    @ExceptionHandler(MissingServletRequestPartException.class)
    public ResponseEntity<ExceptionResponse> handleMissingPart(
            HttpServletRequest request,
            Locale locale
    ) {

        return build(
                "missing.parameter",
                HttpStatus.BAD_REQUEST,
                request,
                locale
        );
    }

    /**
     * A required request parameter is missing.
     */
    @ExceptionHandler(MissingServletRequestParameterException.class)
    public ResponseEntity<ExceptionResponse> handleMissingParameter(
            HttpServletRequest request,
            Locale locale
    ) {

        return build(
                "missing.parameter",
                HttpStatus.BAD_REQUEST,
                request,
                locale
        );
    }

    /**
     * A request parameter or path variable has the wrong type
     * (e.g. "abc" for a Long id).
     */
    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ResponseEntity<ExceptionResponse> handleTypeMismatch(
            HttpServletRequest request,
            Locale locale
    ) {

        return build(
                "invalid.parameter",
                HttpStatus.BAD_REQUEST,
                request,
                locale
        );
    }

    /**
     * Uniqueness or constraint violations that slipped past the explicit
     * service checks (concurrent writes, race conditions).
     */
    @ExceptionHandler(DataIntegrityViolationException.class)
    public ResponseEntity<ExceptionResponse> handleDataIntegrityViolation(
            DataIntegrityViolationException ex,
            HttpServletRequest request,
            Locale locale
    ) {

        log.warn("Data integrity violation on {}: {}",
                request.getRequestURI(),
                ex.getMostSpecificCause().getMessage()
        );

        return build(
                "data.integrity.violation",
                HttpStatus.CONFLICT,
                request,
                locale
        );
    }

    /**
     * No handler matched the request path (static resources included).
     */
    @ExceptionHandler(NoResourceFoundException.class)
    public ResponseEntity<ExceptionResponse> handleNoResourceFound(
            HttpServletRequest request,
            Locale locale
    ) {

        return build(
                "resource.not.found",
                HttpStatus.NOT_FOUND,
                request,
                locale
        );
    }

    /**
     * Last-resort handler: never leak internal details to clients.
     */
    @ExceptionHandler(Exception.class)
    public ResponseEntity<ExceptionResponse> handleUnexpected(
            Exception ex,
            HttpServletRequest request,
            Locale locale
    ) {

        log.error("Unhandled exception on {}", request.getRequestURI(), ex);

        return build(
                "internal.error",
                HttpStatus.INTERNAL_SERVER_ERROR,
                request,
                locale
        );
    }

    /*
     * ------------------------------------------------------------------
     * Helpers
     * ------------------------------------------------------------------
     */

    private ResponseEntity<ExceptionResponse> build(
            String errorKey,
            HttpStatus status,
            HttpServletRequest request,
            Locale locale
    ) {

        return ResponseEntity
                .status(status)
                .body(new ExceptionResponse(
                        errorKey,
                        resolveMessage(errorKey, null, locale),
                        status.value(),
                        request.getRequestURI(),
                        System.currentTimeMillis(),
                        getTraceId()
                ));
    }

    /**
     * Resolves a message key and never fails: if the key is missing from
     * every bundle the raw key is returned instead of throwing.
     */
    private String resolveMessage(String errorKey, Object[] args, Locale locale) {

        try {
            return messageSource.getMessage(errorKey, args, locale);
        } catch (NoSuchMessageException ex) {
            return errorKey;
        }
    }

    private String getTraceId() {
        return MDC.get("traceId");
    }
}
