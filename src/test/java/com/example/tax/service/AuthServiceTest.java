package com.example.tax.service;

import com.example.tax.dto.AuditLogFilter;
import com.example.tax.exception.BusinessException;
import com.example.tax.exception.ErrorCode;
import com.example.tax.exception.ValidationException;
import com.example.tax.model.OperationLog;
import com.example.tax.security.SessionUser;
import com.example.tax.support.DatabaseTestBase;
import com.example.tax.support.TestDatabase;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.sql.Timestamp;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class AuthServiceTest extends DatabaseTestBase {

    @Test
    @DisplayName("AUTH-01 正确账号密码可登录并加载角色权限")
    void auth01LoginSuccess() throws Exception {
        SessionUser user = login("clerk1", "Clerk@123");

        assertEquals(2L, user.getId());
        assertEquals("张经办", user.getDisplayName());
        assertTrue(user.hasRole("CLERK"));
        assertTrue(user.hasPermission("declaration:create"));
        assertTrue(user.hasPermission("declaration:submit"));
        assertFalse(user.hasPermission("review:manage"));
        assertEquals("业务经办人", user.getRoleLabel());
    }

    @Test
    @DisplayName("AUTH-02 错误密码被拒绝且写入失败审计")
    void auth02WrongPassword() {
        BusinessException exception = assertThrows(BusinessException.class,
                () -> login("clerk1", "WrongPassword1"));
        assertEquals("账号或密码错误", exception.getMessage());

        AuditLogFilter filter = new AuditLogFilter();
        filter.setOperationType("LOGIN");
        filter.setResult("FAILURE");
        try {
            List<OperationLog> logs = new AuditService().search(filter, 0, 20).getItems();
            assertTrue(logs.stream().anyMatch(log -> log.getSummary() != null
                    && log.getSummary().contains("登录失败")));
            assertFalse(logs.stream().anyMatch(log -> log.getSummary() != null
                    && log.getSummary().contains("WrongPassword1")));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    @Test
    @DisplayName("AUTH-03 停用账号不能登录")
    void auth03DisabledUser() {
        BusinessException exception = assertThrows(BusinessException.class,
                () -> login("disabled1", "Disabled@123"));
        assertEquals("账号已停用，请联系系统管理员", exception.getMessage());
        assertEquals(0L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_operation_log WHERE operator_id = 6 "
                        + "AND operation_type = 'LOGIN' AND result = 'SUCCESS'"));
    }

    @Test
    @DisplayName("AUTH-04 登录账号不存在时返回统一错误，避免账号枚举")
    void auth04UnknownUser() {
        BusinessException exception = assertThrows(BusinessException.class,
                () -> login("nobody", "Nobody@123"));
        assertEquals("账号或密码错误", exception.getMessage());
    }

    @Test
    @DisplayName("AUTH-05 自助注册创建只读账号并可登录")
    void auth05PublicRegistrationCreatesViewer() throws Exception {
        AuthService service = new AuthService();
        long userId = service.register("new_student", "新同学",
                "Register123", "Register123", "test-register");

        assertTrue(userId > 0);
        SessionUser registered = login("new_student", "Register123");
        assertTrue(registered.hasRole("VIEWER"));
        assertTrue(registered.hasPermission("dashboard:view"));
        assertFalse(registered.hasPermission("declaration:create"));
        assertEquals("只读用户", registered.getRoleLabel());
    }

    @Test
    @DisplayName("AUTH-07 注销写入 LOGOUT 审计且不含敏感信息")
    void auth07LogoutAudit() throws Exception {
        SessionUser user = login("clerk1", "Clerk@123");

        new AuthService().logout(user, "trace-logout-07");

        assertEquals(1L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_operation_log WHERE operation_type = 'LOGOUT' "
                        + "AND operator_id = 2 AND result = 'SUCCESS' "
                        + "AND trace_id = 'trace-logout-07'"));
        AuditLogFilter filter = new AuditLogFilter();
        filter.setOperationType("LOGOUT");
        List<OperationLog> logs = new AuditService().search(filter, 0, 20).getItems();
        OperationLog log = logs.stream()
                .filter(item -> "trace-logout-07".equals(item.getTraceId()))
                .findFirst()
                .orElseThrow(() -> new AssertionError("LOGOUT audit log not found"));
        assertEquals("LOGOUT", log.getOperationType());
        assertEquals(2L, log.getOperatorId());
        assertEquals("SUCCESS", log.getResult());
        assertEquals("退出登录", log.getSummary());
        String summary = log.getSummary().toLowerCase();
        assertFalse(summary.contains("password"));
        assertFalse(summary.contains("token"));
        assertFalse(summary.contains("cookie"));
        assertFalse(summary.contains("clerk@123"));
    }

    @Test
    @DisplayName("AUTH-08 未登录注销不写入审计")
    void auth08LogoutWithoutUserWritesNoAudit() throws Exception {
        long before = TestDatabase.count("SELECT COUNT(*) FROM sys_operation_log");

        new AuthService().logout(null, "trace-logout-null");

        assertEquals(before, TestDatabase.count("SELECT COUNT(*) FROM sys_operation_log"));
        assertEquals(0L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_operation_log WHERE operation_type = 'LOGOUT'"));
    }

    @Test
    @DisplayName("AUTH-09 连续 5 次密码错误后短时锁定并写入失败审计")
    void auth09LockAfterRepeatedFailures() throws Exception {
        AuthService service = new AuthService();
        for (int i = 0; i < 5; i++) {
            BusinessException failure = assertThrows(BusinessException.class,
                    () -> service.login("clerk1", "WrongPassword1", "test-lock"));
            assertEquals("账号或密码错误", failure.getMessage());
        }

        BusinessException locked = assertThrows(BusinessException.class,
                () -> service.login("clerk1", "Clerk@123", "test-lock-6"));
        assertEquals("登录失败次数过多，请稍后再试", locked.getMessage());
        assertEquals(1L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_user WHERE id = 2 AND failed_login_count = 5 "
                        + "AND locked_until IS NOT NULL"));
        assertEquals(1L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_operation_log WHERE operation_type = 'LOGIN' "
                        + "AND result = 'FAILURE' AND summary LIKE '%账号已锁定%'"));
        long failureCount = TestDatabase.count(
                "SELECT COUNT(*) FROM sys_operation_log WHERE operation_type = 'LOGIN' "
                        + "AND result = 'FAILURE' AND summary LIKE '%账号或密码错误%'");
        assertEquals(5L, failureCount);
        AuditLogFilter filter = new AuditLogFilter();
        filter.setOperationType("LOGIN");
        filter.setResult("FAILURE");
        List<OperationLog> logs = new AuditService().search(filter, 0, 20).getItems();
        String summaries = logs.stream().map(OperationLog::getSummary).reduce("", String::concat);
        assertFalse(summaries.toLowerCase().contains("clerk@123"));
        assertFalse(summaries.toLowerCase().contains("wrongpassword1"));
    }

    @Test
    @DisplayName("AUTH-10 成功登录会重置失败次数和锁定状态")
    void auth10SuccessfulLoginResetsFailures() throws Exception {
        AuthService service = new AuthService();
        for (int i = 0; i < 4; i++) {
            assertThrows(BusinessException.class,
                    () -> service.login("clerk1", "WrongPassword1", "test-reset"));
        }
        assertEquals(1L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_user WHERE id = 2 AND failed_login_count = 4"));

        SessionUser user = service.login("clerk1", "Clerk@123", "test-reset-ok");

        assertEquals(2L, user.getId());
        assertEquals(1L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_user WHERE id = 2 AND failed_login_count = 0 "
                        + "AND locked_until IS NULL"));
    }

    @Test
    @DisplayName("AUTH-11 锁定到期后允许正确密码登录并清除锁定")
    void auth11ExpiredLockAllowsLogin() throws Exception {
        AuthService service = new AuthService();
        for (int i = 0; i < 5; i++) {
            assertThrows(BusinessException.class,
                    () -> service.login("clerk1", "WrongPassword1", "test-expired"));
        }
        TestDatabase.execute("UPDATE sys_user SET locked_until = ? WHERE id = 2",
                new Timestamp(System.currentTimeMillis() - 60_000L));

        SessionUser user = service.login("clerk1", "Clerk@123", "test-expired-ok");

        assertEquals(2L, user.getId());
        assertEquals(1L, TestDatabase.count(
                "SELECT COUNT(*) FROM sys_user WHERE id = 2 AND failed_login_count = 0 "
                        + "AND locked_until IS NULL"));
    }

    @Test
    @DisplayName("AUTH-12 登录失败异常携带错误码与 HTTP 状态")
    void auth12LoginErrorCodeAndHttpStatus() throws Exception {
        AuthService service = new AuthService();

        BusinessException unknown = assertThrows(BusinessException.class,
                () -> service.login("nobody", "Nobody@123", "test-status"));
        assertEquals(ErrorCode.AUTH_INVALID_CREDENTIALS.getCode(), unknown.getCode());
        assertEquals(401, unknown.getHttpStatus());

        BusinessException disabled = assertThrows(BusinessException.class,
                () -> service.login("disabled1", "Disabled@123", "test-status"));
        assertEquals(ErrorCode.AUTH_ACCOUNT_DISABLED.getCode(), disabled.getCode());
        assertEquals(403, disabled.getHttpStatus());

        for (int i = 0; i < 5; i++) {
            assertThrows(BusinessException.class,
                    () -> service.login("clerk1", "WrongPassword1", "test-status"));
        }
        BusinessException locked = assertThrows(BusinessException.class,
                () -> service.login("clerk1", "Clerk@123", "test-status"));
        assertEquals(ErrorCode.AUTH_ACCOUNT_LOCKED.getCode(), locked.getCode());
        assertEquals(423, locked.getHttpStatus());
    }

    @Test
    @DisplayName("AUTH-06 自助注册拒绝重复账号和弱密码")
    void auth06PublicRegistrationValidation() throws Exception {
        AuthService service = new AuthService();
        service.register("unique_user", "唯一用户",
                "Register123", "Register123", "test-register");

        ValidationException duplicate = assertThrows(ValidationException.class,
                () -> service.register("unique_user", "重复用户",
                        "Register123", "Register123", "test-register"));
        assertTrue(duplicate.getFieldErrors().containsKey("username"));

        ValidationException weakPassword = assertThrows(ValidationException.class,
                () -> service.register("weak_password", "弱密码用户",
                        "12345678", "12345678", "test-register"));
        assertTrue(weakPassword.getFieldErrors().containsKey("password"));
    }
}
