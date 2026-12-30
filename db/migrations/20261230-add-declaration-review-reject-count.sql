SET @reject_count_exists = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'declaration_review'
      AND column_name = 'reject_count'
);
SET @add_reject_count_sql = IF(
    @reject_count_exists = 0,
    'ALTER TABLE declaration_review ADD COLUMN reject_count INT NOT NULL DEFAULT 0',
    'DO 0'
);
PREPARE add_reject_count_statement FROM @add_reject_count_sql;
EXECUTE add_reject_count_statement;
DEALLOCATE PREPARE add_reject_count_statement;

UPDATE declaration_review target
JOIN (
    SELECT id,
           SUM(CASE WHEN review_action = 'RETURN' THEN 1 ELSE 0 END)
               OVER (
                   PARTITION BY declaration_id
                   ORDER BY reviewed_at, id
                   ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
               ) AS cumulative_count
    FROM declaration_review
) calculated ON calculated.id = target.id
SET target.reject_count = calculated.cumulative_count;
