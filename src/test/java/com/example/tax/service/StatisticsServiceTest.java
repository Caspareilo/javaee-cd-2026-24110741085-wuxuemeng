package com.example.tax.service;

import com.example.tax.dto.StatisticsSummary;
import com.example.tax.support.DatabaseTestBase;
import com.example.tax.support.TestDatabase;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.sql.Date;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class StatisticsServiceTest extends DatabaseTestBase {

    @Test
    @DisplayName("STAT-01 统计汇总与状态分布")
    void stat01Summary() throws Exception {
        StatisticsSummary summary = new StatisticsService().summary(analyst(), 6);

        assertEquals(12L, summary.getTotalCount());
        assertEquals(2L, summary.getDraftCount());
        assertEquals(3L, summary.getPendingCount());
        assertEquals(1L, summary.getReturnedCount());
        assertEquals(5L, summary.getApprovedCount());
        assertEquals(1L, summary.getWithdrawnCount());
        assertEquals(0, new java.math.BigDecimal("1678000.00")
                .compareTo(summary.getTotalAmount()));
        assertEquals("83.3%", summary.getApprovalRateText());
        assertEquals(5, summary.getStatusDistribution().size());
        assertEquals(6, summary.getMonthlyTrend().size());
        assertEquals(12L, summary.getMonthlyTrend().stream()
                .mapToLong(point -> point.getCount()).sum());
        assertEquals(4, summary.getTypeDistribution().size());
        assertNotNull(summary.getTaxpayerTypeDistribution());
    }

    @Test
    @DisplayName("STAT-02 经办人统计只包含本人创建的申报")
    void stat02ClerkScope() throws Exception {
        TestDatabase.execute("INSERT INTO tax_declaration (declaration_no, taxpayer_id, "
                        + "taxpayer_name_snapshot, declaration_type_id, declaration_type_snapshot, "
                        + "template_id, template_version_no, period_start, period_end, status, "
                        + "declared_amount, form_data_json, created_by) "
                        + "VALUES ('SCOPE-TEST-001', 1, '晨星数字科技（演示）有限公司', 1, "
                        + "'增值税及附加税费申报', 1, 1, ?, ?, 'DRAFT', 100.00, '{}', 1)",
                Date.valueOf("2026-07-01"), Date.valueOf("2026-07-31"));

        StatisticsService service = new StatisticsService();
        assertEquals(13L, service.summary(admin(), 6).getTotalCount());
        assertEquals(12L, service.summary(clerk(), 6).getTotalCount());
    }

    @Test
    @DisplayName("STAT-03 无数据范围返回空分布、零月份和空通过率")
    void stat03EmptyScopeAndZeroApprovalRate() throws Exception {
        StatisticsService service = new StatisticsService(
                fixedClock("2026-12-15T04:00:00Z"));
        StatisticsSummary summary = service.summary(viewer(), 12);

        assertEquals(0L, summary.getTotalCount());
        assertEquals(0, BigDecimal.ZERO.compareTo(summary.getTotalAmount()));
        assertTrue(summary.getTypeDistribution().isEmpty());
        assertTrue(summary.getTaxpayerTypeDistribution().isEmpty());
        assertEquals(12, summary.getMonthlyTrend().size());
        assertTrue(summary.getMonthlyTrend().stream().allMatch(point ->
                point.getCount() == 0L && BigDecimal.ZERO.compareTo(point.getAmount()) == 0));
        assertEquals("—", summary.getApprovalRateText());
    }

    @Test
    @DisplayName("STAT-04 无数据月份补零且补足所选月数")
    void stat04NoDataMonthsAreFilled() throws Exception {
        StatisticsService service = new StatisticsService(
                fixedClock("2026-12-15T04:00:00Z"));
        StatisticsSummary summary = service.summary(analyst(), 6);

        assertEquals(6, summary.getMonthlyTrend().size());
        assertEquals("2026-07", summary.getMonthlyTrend().get(0).getMonth());
        assertEquals("2026-12", summary.getMonthlyTrend().get(5).getMonth());
        assertEquals(0L, summary.getMonthlyTrend().get(4).getCount());
        assertEquals(0, BigDecimal.ZERO.compareTo(
                summary.getMonthlyTrend().get(4).getAmount()));
    }

    @Test
    @DisplayName("STAT-05 月度边界使用左闭右开且金额保留分精度")
    void stat05MonthBoundaryAndAmountPrecision() throws Exception {
        TestDatabase.execute("INSERT INTO tax_declaration (declaration_no, taxpayer_id, "
                        + "taxpayer_name_snapshot, declaration_type_id, declaration_type_snapshot, "
                        + "template_id, template_version_no, period_start, period_end, status, "
                        + "declared_amount, form_data_json, created_by, created_at) VALUES "
                        + "('BOUNDARY-OUT', 1, '晨星数字科技（演示）有限公司', 1, "
                        + "'增值税及附加税费申报', 1, 1, ?, ?, 'DRAFT', 0.20, '{}', 5, ?), "
                        + "('BOUNDARY-IN', 1, '晨星数字科技（演示）有限公司', 1, "
                        + "'增值税及附加税费申报', 1, 1, ?, ?, 'DRAFT', 0.10, '{}', 5, ?)",
                Date.valueOf("2026-09-01"), Date.valueOf("2026-09-30"),
                java.sql.Timestamp.valueOf("2026-09-30 23:59:59"),
                Date.valueOf("2026-10-01"), Date.valueOf("2026-10-31"),
                java.sql.Timestamp.valueOf("2026-10-01 00:00:00"));

        StatisticsSummary summary = new StatisticsService(
                fixedClock("2026-10-15T04:00:00Z")).summary(viewer(), 1);

        assertEquals(1, summary.getMonthlyTrend().size());
        assertEquals(1L, summary.getMonthlyTrend().get(0).getCount());
        assertEquals(0, new BigDecimal("0.10").compareTo(
                summary.getMonthlyTrend().get(0).getAmount()));
        assertFalse(summary.getTypeDistribution().isEmpty());
    }

    private Clock fixedClock(String instant) {
        return Clock.fixed(Instant.parse(instant), ZoneId.of("Asia/Shanghai"));
    }
}
