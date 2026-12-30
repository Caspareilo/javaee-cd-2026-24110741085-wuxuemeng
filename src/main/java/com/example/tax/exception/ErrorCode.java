package com.example.tax.exception;

/**
 * Stable error codes exposed to callers and mapped to HTTP status by actions.
 */
public enum ErrorCode {

    BUSINESS_ERROR("BUSINESS_ERROR", 400),
    VALIDATION_ERROR("VALIDATION_ERROR", 400),
    FORBIDDEN("FORBIDDEN", 403),
    NOT_FOUND("NOT_FOUND", 404),
    AUTH_INVALID_CREDENTIALS("AUTH_INVALID_CREDENTIALS", 401),
    AUTH_ACCOUNT_LOCKED("AUTH_ACCOUNT_LOCKED", 423),
    AUTH_ACCOUNT_DISABLED("AUTH_ACCOUNT_DISABLED", 403),
    AUTH_NO_ROLE("AUTH_NO_ROLE", 403);

    private final String code;
    private final int httpStatus;

    ErrorCode(String code, int httpStatus) {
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
