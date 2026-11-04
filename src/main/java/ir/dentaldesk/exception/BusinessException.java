package ir.dentaldesk.exception;

import lombok.Getter;

@Getter
public class BusinessException extends RuntimeException {

    private final String errorKey;
    private final Object[] args;

    public BusinessException(String errorKey, Object... args) {
        this.errorKey = errorKey;
        this.args = args;
    }

}