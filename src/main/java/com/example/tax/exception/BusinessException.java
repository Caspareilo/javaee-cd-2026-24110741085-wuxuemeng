package com.example.tax.exception;

public class BusinessException extends AppException {

    private static final long serialVersionUID = 1L;

    public BusinessException(String message) {
        super(ErrorCode.BUSINESS_ERROR, message);
    }

    public BusinessException(String message, Throwable cause) {
        super(ErrorCode.BUSINESS_ERROR.getCode(), message,
                ErrorCode.BUSINESS_ERROR.getHttpStatus(), cause);
    }

    public BusinessException(ErrorCode errorCode, String message) {
        super(errorCode, message);
    }
}
