package com.example.tax.service;

import com.example.tax.dao.DeclarationDao;
import com.example.tax.dao.StatisticsDao;
import com.example.tax.dto.MonthlyPoint;
import com.example.tax.dto.StatisticsSummary;
import com.example.tax.dto.StatusCount;
import com.example.tax.dto.TypeAmount;
import com.example.tax.exception.ForbiddenException;
import com.example.tax.model.TaxDeclaration;
import com.example.tax.security.PermissionCodes;
import com.example.tax.security.SessionUser;
import com.example.tax.util.Db;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.Clock;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class StatisticsService {

    private static final String[] STATUS_ORDER = {
            TaxDeclaration.STATUS_DRAFT,
            TaxDeclaration.STATUS_PENDING,
            TaxDeclaration.STATUS_RETURNED,
            TaxDeclaration.STATUS_APPROVED,
            TaxDeclaration.STATUS_WITHDRAWN
    };

    private final DeclarationDao declarationDao = new DeclarationDao();
    private final StatisticsDao statisticsDao = new StatisticsDao();
    private final Clock clock;

    public StatisticsService() {
        this(Clock.systemDefaultZone());
    }

    StatisticsService(Clock clock) {
        this.clock = clock;
    }

    public StatisticsSummary summary(SessionUser actor, int months) throws SQLException {
        if (actor == null || (!actor.hasPermission(PermissionCodes.STATISTICS_VIEW)
                && !actor.hasPermission(PermissionCodes.DASHBOARD_VIEW))) {
            throw new ForbiddenException("无权查看统计数据");
        }
        Long creatorId = scopeCreator(actor);
        try (Connection connection = Db.getConnection()) {
            StatisticsDao.Aggregate aggregate = statisticsDao.aggregate(connection,
                    firstDayOfWindow(months), creatorId);
            Map<String, Long> counts = new LinkedHashMap<>();
            BigDecimal totalAmount = BigDecimal.ZERO;
            List<TypeAmount> types = new ArrayList<>();
            List<TypeAmount> taxpayerTypes = new ArrayList<>();
            List<MonthlyPoint> monthlyRows = new ArrayList<>();
            for (StatisticsDao.Bucket bucket : aggregate.getRows()) {
                switch (bucket.getKind()) {
                    case "STATUS":
                        counts.put(bucket.getGroupKey(), bucket.getCount());
                        totalAmount = totalAmount.add(bucket.getAmount());
                        break;
                    case "TYPE":
                        types.add(new TypeAmount(bucket.getGroupKey(), bucket.getCount(),
                                bucket.getAmount()));
                        break;
                    case "TAXPAYER_TYPE":
                        taxpayerTypes.add(new TypeAmount(
                                com.example.tax.model.Taxpayer.taxpayerTypeLabel(
                                        bucket.getGroupKey()),
                                bucket.getCount(), bucket.getAmount()));
                        break;
                    case "MONTH":
                        monthlyRows.add(new MonthlyPoint(String.format("%04d-%02d",
                                bucket.getPeriodYear(), bucket.getPeriodMonth()),
                                bucket.getCount(), bucket.getAmount()));
                        break;
                    default:
                        throw new IllegalStateException("未知统计结果类型: " + bucket.getKind());
                }
            }
            StatisticsSummary summary = new StatisticsSummary();
            summary.setDraftCount(counts.getOrDefault(TaxDeclaration.STATUS_DRAFT, 0L));
            summary.setPendingCount(counts.getOrDefault(TaxDeclaration.STATUS_PENDING, 0L));
            summary.setReturnedCount(counts.getOrDefault(TaxDeclaration.STATUS_RETURNED, 0L));
            summary.setApprovedCount(counts.getOrDefault(TaxDeclaration.STATUS_APPROVED, 0L));
            summary.setWithdrawnCount(counts.getOrDefault(TaxDeclaration.STATUS_WITHDRAWN, 0L));
            summary.setTotalCount(counts.values().stream().mapToLong(Long::longValue).sum());
            summary.setTotalAmount(totalAmount);

            List<StatusCount> distribution = new ArrayList<>();
            for (String status : STATUS_ORDER) {
                distribution.add(new StatusCount(status, TaxDeclaration.statusLabel(status),
                        counts.getOrDefault(status, 0L)));
            }
            summary.setStatusDistribution(distribution);
            summary.setMonthlyTrend(fillMonths(monthlyRows, months));
            types.sort((left, right) -> right.getAmount().compareTo(left.getAmount()));
            taxpayerTypes.sort((left, right) ->
                    right.getAmount().compareTo(left.getAmount()));
            summary.setTypeDistribution(types);
            summary.setTaxpayerTypeDistribution(taxpayerTypes);
            return summary;
        }
    }

    /**
     * Analysts/admins see all data; reviewers need the global workload; clerks and
     * viewers only see declarations they created.
     */
    private Long scopeCreator(SessionUser actor) {
        if (actor.hasPermission(PermissionCodes.STATISTICS_VIEW)
                || actor.hasPermission(PermissionCodes.REVIEW_MANAGE)) {
            return null;
        }
        return actor.getId();
    }

    public List<TaxDeclaration> recentDeclarations(int limit) throws SQLException {
        try (Connection connection = Db.getConnection()) {
            return declarationDao.recent(connection, limit);
        }
    }

    public BigDecimal totalAmount() throws SQLException {
        try (Connection connection = Db.getConnection()) {
            return declarationDao.sumAmount(connection);
        }
    }

    private List<MonthlyPoint> fillMonths(List<MonthlyPoint> rows, int months) {
        Map<String, MonthlyPoint> byMonth = new LinkedHashMap<>();
        for (MonthlyPoint point : rows) {
            byMonth.put(point.getMonth(), point);
        }
        List<MonthlyPoint> result = new ArrayList<>();
        YearMonth cursor = YearMonth.from(firstDayOfWindow(months));
        for (int i = 0; i < months; i++) {
            String key = cursor.toString();
            MonthlyPoint existing = byMonth.get(key);
            result.add(existing == null
                    ? new MonthlyPoint(key, 0, BigDecimal.ZERO) : existing);
            cursor = cursor.plusMonths(1);
        }
        return result;
    }

    private LocalDate firstDayOfWindow(int months) {
        int safeMonths = Math.max(months, 1);
        return YearMonth.now(clock).minusMonths(safeMonths - 1L).atDay(1);
    }
}
