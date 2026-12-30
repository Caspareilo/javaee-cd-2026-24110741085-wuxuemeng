package com.example.tax.dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * Executes all dashboard equality metrics as one database aggregate query.
 *
 * <p>The branches deliberately retain the historical metric semantics:
 * status counts include withdrawn declarations, monetary distributions exclude
 * withdrawn declarations, and the monthly trend includes every status.</p>
 */
public class StatisticsDao {

    /**
     * Keeps the aggregate query on the baseline plans measured by
     * scripts/run-mysql-performance.ps1: without these hints MySQL 8.0.46 picks
     * idx_declaration_pending_review for the deleted=0 prefix and
     * idx_declaration_taxpayer_period for the per-taxpayer probe on the global
     * aggregate. Both indexes are declared in db/schema.sql.
     */
    private static final String STATISTICS_INDEX_HINT =
            " IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)";

    public Aggregate aggregate(Connection connection, LocalDate fromMonth, Long creatorId)
            throws SQLException {
        Timestamp from = Timestamp.valueOf(fromMonth.withDayOfMonth(1).atStartOfDay());
        StringBuilder sql = new StringBuilder();
        List<Object> params = new ArrayList<>();
        String indexHint = indexHintFor(connection);

        appendStatusBranch(sql, params, creatorId, indexHint);
        sql.append(" UNION ALL ");
        appendTypeBranch(sql, params, creatorId, indexHint);
        sql.append(" UNION ALL ");
        appendTaxpayerTypeBranch(sql, params, creatorId, indexHint);
        sql.append(" UNION ALL ");
        appendMonthBranch(sql, params, from, creatorId, indexHint);

        List<Bucket> rows = Jdbc.query(connection, sql.toString(),
                rs -> new Bucket(rs.getString("kind"), rs.getString("group_key"),
                        rs.getInt("period_year"), rs.getInt("period_month"),
                        rs.getLong("cnt"), rs.getBigDecimal("amount")),
                params.toArray());
        return new Aggregate(rows);
    }

    /**
     * The IGNORE INDEX hint is MySQL-only syntax; H2 (used by the test
     * database) rejects it, so it is emitted only on MySQL connections.
     */
    private static String indexHintFor(Connection connection) throws SQLException {
        String product = connection.getMetaData().getDatabaseProductName();
        return product != null && product.toLowerCase().contains("mysql")
                ? STATISTICS_INDEX_HINT : "";
    }

    private void appendStatusBranch(StringBuilder sql, List<Object> params, Long creatorId,
                                    String indexHint) {
        sql.append("SELECT 'STATUS' AS kind, status AS group_key, NULL AS period_year, ")
                .append("NULL AS period_month, ")
                .append("COUNT(*) AS cnt, COALESCE(SUM(CASE WHEN status <> 'WITHDRAWN' ")
                .append("THEN declared_amount ELSE 0 END), 0) AS amount ")
                .append("FROM tax_declaration").append(indexHint)
                .append(" WHERE deleted = 0");
        appendCreator(sql, params, creatorId);
        sql.append(" GROUP BY status");
    }

    private void appendTypeBranch(StringBuilder sql, List<Object> params, Long creatorId,
                                  String indexHint) {
        sql.append("SELECT 'TYPE' AS kind, dt.type_name AS group_key, NULL AS period_year, ")
                .append("NULL AS period_month, ")
                .append("COUNT(*) AS cnt, COALESCE(SUM(d.declared_amount), 0) AS amount ")
                .append("FROM tax_declaration d").append(indexHint)
                .append(" JOIN declaration_type dt ON dt.id = d.declaration_type_id ")
                .append("WHERE d.deleted = 0 AND d.status <> 'WITHDRAWN'");
        appendCreator(sql, params, creatorId, "d.created_by");
        sql.append(" GROUP BY dt.id, dt.type_name");
    }

    private void appendTaxpayerTypeBranch(StringBuilder sql, List<Object> params,
                                          Long creatorId, String indexHint) {
        sql.append("SELECT 'TAXPAYER_TYPE' AS kind, t.taxpayer_type AS group_key, ")
                .append("NULL AS period_year, NULL AS period_month, COUNT(*) AS cnt, ")
                .append("COALESCE(SUM(d.declared_amount), 0) AS amount ")
                .append("FROM tax_declaration d").append(indexHint)
                .append(" JOIN taxpayer t ON t.id = d.taxpayer_id ")
                .append("WHERE d.deleted = 0 AND d.status <> 'WITHDRAWN'");
        appendCreator(sql, params, creatorId, "d.created_by");
        sql.append(" GROUP BY t.taxpayer_type");
    }

    private void appendMonthBranch(StringBuilder sql, List<Object> params, Timestamp from,
                                   Long creatorId, String indexHint) {
        sql.append("SELECT 'MONTH' AS kind, '' AS group_key, ")
                .append("EXTRACT(YEAR FROM created_at) AS period_year, ")
                .append("EXTRACT(MONTH FROM created_at) AS period_month, ")
                .append("COUNT(*) AS cnt, ")
                .append("COALESCE(SUM(declared_amount), 0) AS amount ")
                .append("FROM tax_declaration").append(indexHint)
                .append(" WHERE deleted = 0 AND created_at >= ?");
        params.add(from);
        appendCreator(sql, params, creatorId);
        sql.append(" GROUP BY EXTRACT(YEAR FROM created_at), ")
                .append("EXTRACT(MONTH FROM created_at)");
    }

    private void appendCreator(StringBuilder sql, List<Object> params, Long creatorId) {
        appendCreator(sql, params, creatorId, "created_by");
    }

    private void appendCreator(StringBuilder sql, List<Object> params, Long creatorId,
                               String column) {
        if (creatorId != null) {
            sql.append(" AND ").append(column).append(" = ?");
            params.add(creatorId);
        }
    }

    public static final class Aggregate {
        private final List<Bucket> rows;

        private Aggregate(List<Bucket> rows) {
            this.rows = rows;
        }

        public List<Bucket> getRows() {
            return rows;
        }
    }

    public static final class Bucket {
        private final String kind;
        private final String groupKey;
        private final int periodYear;
        private final int periodMonth;
        private final long count;
        private final BigDecimal amount;

        private Bucket(String kind, String groupKey, int periodYear, int periodMonth,
                       long count, BigDecimal amount) {
            this.kind = kind;
            this.groupKey = groupKey;
            this.periodYear = periodYear;
            this.periodMonth = periodMonth;
            this.count = count;
            this.amount = amount == null ? BigDecimal.ZERO : amount;
        }

        public String getKind() {
            return kind;
        }

        public String getGroupKey() {
            return groupKey;
        }

        public int getPeriodYear() {
            return periodYear;
        }

        public int getPeriodMonth() {
            return periodMonth;
        }

        public long getCount() {
            return count;
        }

        public BigDecimal getAmount() {
            return amount;
        }
    }
}
