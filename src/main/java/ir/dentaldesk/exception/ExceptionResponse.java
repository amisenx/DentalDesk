package ir.dentaldesk.exception;

public record ExceptionResponse(
        String error,
        String message,
        int status,
        String path,
        long timestamp,
        String traceId
) {
}