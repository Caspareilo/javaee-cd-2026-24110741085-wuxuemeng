package com.example.tax.integration;

import com.example.tax.dto.DeclarationFilter;
import com.example.tax.dto.Page;
import com.example.tax.dto.StatisticsSummary;
import com.example.tax.dto.TaxpayerFilter;
import com.example.tax.model.TaxDeclaration;
import com.example.tax.model.Taxpayer;
import com.example.tax.security.SessionUser;
import com.example.tax.service.AuthService;
import com.example.tax.service.DeclarationService;
import com.example.tax.service.StatisticsService;
import com.example.tax.service.TaxpayerService;
import com.example.tax.util.Db;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.sql.Connection;
import java.sql.DatabaseMetaData;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Real MySQL integration entry point. Run through the mysql-it Maven profile after
 * db/schema.sql and db/seed-demo.sql have been loaded into an isolated temporary
 * instance. Credentials are read only from TAX_DB_* environment variables.
 */
class MySqlIntegrationIT {

    @BeforeAll
    static void requireMySql() {
        String url = System.getenv("TAX_DB_URL");
        Assumptions.assumeTrue(url != null && url.startsWith("jdbc:mysql://"),
                "mysql-it requires TAX_DB_URL and an isolated MySQL 8 instance");
    }

    @AfterAll
    static void closePool() {
        Db.resetForTests();
    }

    @Test
    @DisplayName("MYSQL-IT 原生 MySQL 8 登录、查询和数据库聚合统计")
    void originalMySqlWorkflow() throws Exception {
        try (Connection connection = Db.getConnection()) {
            DatabaseMetaData metadata = connection.getMetaData();
            assertTrue(metadata.getDatabaseProductVersion().startsWith("8.0."),
                    "本入口要求原生 MySQL 8.0 系列");
        }

        SessionUser clerk = new AuthService().login("clerk1", "Clerk@123", "mysql-it");
        assertEquals("CLERK", clerk.getRoleCodes().iterator().next());

        TaxpayerFilter taxpayerFilter = new TaxpayerFilter();
        taxpayerFilter.setKeyword("DEMO-COMP-001");
        Page<Taxpayer> taxpayers = new TaxpayerService().list(taxpayerFilter, 1, 10);
        assertEquals(1L, taxpayers.getTotal());
        assertEquals("晨星数字科技（演示）有限公司",
                taxpayers.getItems().get(0).getTaxpayerName());

        Page<TaxDeclaration> declarations = new DeclarationService().listMine(
                clerk, new DeclarationFilter(), 1, 100);
        assertEquals(12L, declarations.getTotal());

        StatisticsSummary summary = new StatisticsService().summary(clerk, 6);
        assertEquals(12L, summary.getTotalCount());
        assertEquals(6, summary.getMonthlyTrend().size());
        assertEquals(4, summary.getTypeDistribution().size());
    }
}
