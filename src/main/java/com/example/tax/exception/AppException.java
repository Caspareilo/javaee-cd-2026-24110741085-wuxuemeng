package com.example.tax.exception;

/**
 * Base unchecked exception for user-facing application failures.
 * Messages are safe to show on pages; stack traces and SQL never are.
 */
public class AppException extends RuntimeException {

    private static final long serialVersionUID = 1L;

    private final String code;
    private final int httpStatus;

    public AppException(String code, String message) {
        this(code, message, 400, null);
    }

    public AppException(String code, String message, int httpStatus) {
        this(code, message, httpStatus, null);
    }

    public AppException(String code, String message, Throwable cause) {
        this(code, message, 400, cause);
    }

    public AppException(ErrorCode errorCode, String message) {
        this(errorCode.getCode(), message, errorCode.getHttpStatus(), null);
    }

    public AppException(ErrorCode errorCode, String message, Throwable cause) {
        this(errorCode.getCode(), message, errorCode.getHttpStatus(), cause);
    }

    protected AppException(String code, String message, int httpStatus, Throwable cause) {
        super(message, cause);
        this.code = code;
        this.httpStatus = httpStatus;
    }

    public String getCode() {
        return code;
    }

    public int getHttpStatus() {
        return httpStatus;
    }
}
