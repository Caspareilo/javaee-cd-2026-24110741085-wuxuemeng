package com.example.tax.service;

import com.example.tax.exception.BusinessException;
import com.example.tax.security.SessionUser;
import com.example.tax.support.DatabaseTestBase;
import com.example.tax.support.TestDatabase;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class UserServiceTest extends DatabaseTestBase {

    @Test
    @DisplayName("USER-01 管理员重置密码必须二次验证当前密码")
    void user01ResetPasswordRequiresAdminPassword() throws Exception {
        SessionUser admin = admin();
        UserService service = new UserService();

        BusinessException missing = assertThrows(BusinessException.class,
                () -> service.resetPassword(admin, 2L, "NewPass123", "", "test-reset"));
        assertEquals("请输入管理员当前密码", missing.getMessage());

        BusinessException wrong = assertThrows(BusinessException.class,
                () -> service.resetPassword(admin, 2L, "NewPass123", "WrongPass1", "test-reset"));
        assertEquals("管理员当前密码不正确", wrong.getMessage());
        assertEquals(0L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_operation_log "
                        + "WHERE operation_type = 'USER_RESET_PASSWORD' AND trace_id = 'test-reset'"));

        String generated = service.resetPassword(admin, 2L, "NewPass123", "Admin@123", "test-reset");
        assertEquals("NewPass123", generated);
        assertEquals(2L, login("clerk1", "NewPass123").getId());
        assertEquals(1L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_operation_log "
                        + "WHERE operation_type = 'USER_RESET_PASSWORD' AND trace_id = 'test-reset'"));
    }
}
