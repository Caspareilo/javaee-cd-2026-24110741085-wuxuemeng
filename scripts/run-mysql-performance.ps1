param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$MySqlHome = '',
    [string]$OutputFile = '',
    [ValidateSet('none', 'ignore-pending-review', 'ignore-pending-review-and-taxpayer-period')]
    [string]$StatisticsIndexHint = 'none'
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
if (-not $MySqlHome) {
    $MySqlHome = Join-Path $ProjectRoot '.work\mysql8\mysql-8.0.46-winx64'
}
if (-not $OutputFile) {
    $testDocs = Get-ChildItem -LiteralPath (Join-Path $ProjectRoot 'docs') -Directory |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'test-plan.md') } |
        Select-Object -First 1
    if (-not $testDocs) {
        throw 'Could not locate docs test directory by test-plan.md.'
    }
    $OutputFile = Join-Path $testDocs.FullName 'mysql-performance-summary.json'
}
$MySqlHome = (Resolve-Path -LiteralPath $MySqlHome).Path
$mysqld = Join-Path $MySqlHome 'bin\mysqld.exe'
$mysql = Join-Path $MySqlHome 'bin\mysql.exe'
$mysqladmin = Join-Path $MySqlHome 'bin\mysqladmin.exe'

function New-RandomPassword {
    $bytes = New-Object byte[] 24
    $generator = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $generator.GetBytes($bytes)
    } finally {
        $generator.Dispose()
    }
    return ([Convert]::ToBase64String($bytes) -replace '[+/=]', 'A')
}

function Invoke-MySql {
    param(
        [string]$Sql,
        [int]$Port,
        [string]$User,
        [string]$Password = '',
        [string]$Database = ''
    )
    $arguments = @('--protocol=TCP', '--host=127.0.0.1', "--port=$Port",
        "--user=$User", '--default-character-set=utf8mb4', '--batch', '--raw',
        '--skip-column-names')
    if ($Database) {
        $arguments += $Database
    }
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = $mysql
    $startInfo.Arguments = ($arguments | ForEach-Object {
        if ($_ -match '\s') { '"' + $_ + '"' } else { $_ }
    }) -join ' '
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardInput = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    if ($Password) {
        $startInfo.Environment['MYSQL_PWD'] = $Password
    }
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    [void]$process.Start()
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($Sql)
    $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $process.StandardInput.BaseStream.Flush()
    $process.StandardInput.Close()
    $stdout = $process.StandardOutput.ReadToEnd()
    $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) {
        throw "MySQL performance command failed (exit $($process.ExitCode)): $stderr"
    }
    return $stdout.Trim()
}

function Wait-MySql {
    param([int]$Port, [System.Diagnostics.Process]$Process)
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'SilentlyContinue'
    for ($attempt = 0; $attempt -lt 60; $attempt++) {
        if ($Process.HasExited) {
            $ErrorActionPreference = $previous
            throw "Temporary MySQL exited during startup (code $($Process.ExitCode))."
        }
        & $mysqladmin --protocol=TCP --host=127.0.0.1 "--port=$Port" `
            --user=root --connect-timeout=1 ping 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $ErrorActionPreference = $previous
            return
        }
        Start-Sleep -Milliseconds 500
    }
    $ErrorActionPreference = $previous
    throw 'Temporary MySQL instance did not become ready.'
}

function Convert-QueryForSqlLiteral {
    param([string]$Sql)
    return $Sql.Replace('\', '\\').Replace("'", "''")
}

$listener = New-Object System.Net.Sockets.TcpListener(
    [System.Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
$listener.Stop()

$runId = [Guid]::NewGuid().ToString('N')
$runRoot = Join-Path $ProjectRoot ".work\mysql-performance-$runId"
$dataDirectory = Join-Path $runRoot 'data'
$logPath = Join-Path $runRoot 'mysqld-error.log'
New-Item -ItemType Directory -Force -Path $dataDirectory | Out-Null

$appPassword = New-RandomPassword
$server = $null
try {
    & $mysqld --no-defaults --initialize-insecure "--basedir=$MySqlHome" `
        "--datadir=$dataDirectory" "--log-error=$logPath"
    if ($LASTEXITCODE -ne 0) {
        throw 'Failed to initialise the performance MySQL data directory.'
    }
    $arguments = "--no-defaults `"--basedir=$MySqlHome`" `"--datadir=$dataDirectory`" " +
        "--port=$port --bind-address=127.0.0.1 --mysqlx=0 " +
        "`"--log-error=$logPath`" --skip-log-bin --local-infile=0"
    $server = Start-Process -FilePath $mysqld -WindowStyle Hidden -PassThru `
        -ArgumentList $arguments
    Wait-MySql -Port $port -Process $server

    Invoke-MySql -Port $port -User root -Sql (
        "CREATE USER 'tax_perf'@'127.0.0.1' IDENTIFIED BY '$appPassword';"
    ) | Out-Null
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $schema = [System.IO.File]::ReadAllText(
        (Join-Path $ProjectRoot 'db\schema.sql'), $utf8)
    $seed = [System.IO.File]::ReadAllText(
        (Join-Path $ProjectRoot 'db\seed-demo.sql'), $utf8)
    Invoke-MySql -Port $port -User root -Sql $schema | Out-Null
    Invoke-MySql -Port $port -User root -Database 'tax_demo' -Sql $seed | Out-Null
    Invoke-MySql -Port $port -User root -Sql (
        "GRANT ALL PRIVILEGES ON tax_demo.* TO 'tax_perf'@'127.0.0.1'; FLUSH PRIVILEGES;"
    ) | Out-Null

    $datasetSql = @'
DROP TABLE IF EXISTS perf_digits;
CREATE TABLE perf_digits (n INT NOT NULL PRIMARY KEY);
INSERT INTO perf_digits VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9);
CREATE TEMPORARY TABLE perf_seq100k AS
SELECT a.n + 10*b.n + 100*c.n + 1000*d.n + 10000*e.n AS n
FROM perf_digits a
CROSS JOIN perf_digits b
CROSS JOIN perf_digits c
CROSS JOIN perf_digits d
CROSS JOIN perf_digits e;
ALTER TABLE perf_seq100k ADD PRIMARY KEY (n);

INSERT INTO taxpayer
    (id, taxpayer_code, taxpayer_name, taxpayer_type, contact_name, contact_phone,
     registration_status, remark, created_at, updated_at, deleted)
SELECT
    1000 + n,
    CONCAT('PERF-', LPAD(n, 6, '0')),
    CONCAT('Performance taxpayer ', LPAD(n, 6, '0')),
    ELT((n % 3) + 1, 'COMPANY', 'INDIVIDUAL', 'INSTITUTION'),
    'Synthetic contact',
    LPAD(CAST(n AS CHAR), 12, '0'),
    IF(n % 10 = 0, 'DISABLED', 'ACTIVE'),
    'Synthetic performance data only',
    '2026-01-01 09:00:00',
    '2026-01-01 09:00:00',
    0
FROM perf_seq100k;

CREATE TEMPORARY TABLE perf_seq500k AS
SELECT a.n + b.n * 100000 AS n
FROM perf_seq100k a
JOIN perf_digits b ON b.n < 5;
ALTER TABLE perf_seq500k ADD PRIMARY KEY (n);

INSERT INTO tax_declaration
    (declaration_no, taxpayer_id, taxpayer_name_snapshot, declaration_type_id,
     declaration_type_snapshot, template_id, template_version_no, period_start,
     period_end, status, declared_amount, form_data_json, created_by, submitted_at,
     last_reviewed_at, version, created_at, updated_at, deleted)
SELECT
    CONCAT('PERF-D-', LPAD(n, 9, '0')),
    1000 + (n % 100000),
    CONCAT('Performance taxpayer ', LPAD(n % 100000, 6, '0')),
    (n % 4) + 1,
    CONCAT('Synthetic declaration type ', (n % 4) + 1),
    ELT((n % 4) + 1, 1, 3, 4, 5),
    1,
    DATE_ADD('2026-01-01', INTERVAL (n % 12) MONTH),
    DATE_SUB(DATE_ADD('2026-02-01', INTERVAL (n % 12) MONTH), INTERVAL 1 DAY),
    ELT((n % 5) + 1, 'DRAFT', 'PENDING_REVIEW', 'RETURNED', 'APPROVED', 'WITHDRAWN'),
    ROUND((n % 1000000) / 100, 2),
    JSON_OBJECT('synthetic', true),
    2 + (n % 5),
    IF(n % 5 = 0, NULL,
       DATE_ADD(TIMESTAMPADD(MONTH, -(n % 12), '2026-12-15 12:00:00'),
                INTERVAL ((n % 80000) + 100) SECOND)),
    IF(n % 5 IN (3, 4),
       DATE_ADD(TIMESTAMPADD(MONTH, -(n % 12), '2026-12-16 12:00:00'),
                INTERVAL ((n % 80000) + 100) SECOND),
       NULL),
    1,
    TIMESTAMPADD(MONTH, -(n % 12), '2026-12-15 12:00:00'),
    TIMESTAMPADD(MONTH, -(n % 12), '2026-12-15 12:00:00'),
    0
FROM perf_seq500k;

DROP TEMPORARY TABLE perf_seq500k;
DROP TEMPORARY TABLE perf_seq100k;
DROP TABLE perf_digits;

CREATE TABLE perf_results (
    id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    phase VARCHAR(10) NOT NULL,
    query_name VARCHAR(80) NOT NULL,
    sample_ms DECIMAL(16,3) NOT NULL
) ENGINE=InnoDB;

DELIMITER //
CREATE PROCEDURE perf_sample(IN p_label VARCHAR(80), IN p_sql TEXT,
                             IN p_warmup INT, IN p_samples INT)
BEGIN
    DECLARE i INT DEFAULT 0;
    DECLARE started DATETIME(6);
    SET @perf_statement = CONCAT(
        'SELECT COUNT(*) INTO @perf_sink FROM (', p_sql, ') perf_wrapped');
    PREPARE prepared_perf FROM @perf_statement;
    WHILE i < p_warmup DO
        EXECUTE prepared_perf;
        SET i = i + 1;
    END WHILE;
    SET i = 0;
    WHILE i < p_samples DO
        SET started = NOW(6);
        EXECUTE prepared_perf;
        INSERT INTO perf_results (phase, query_name, sample_ms)
        VALUES (@perf_phase, p_label,
                TIMESTAMPDIFF(MICROSECOND, started, NOW(6)) / 1000);
        SET i = i + 1;
    END WHILE;
    DEALLOCATE PREPARE prepared_perf;
END//
DELIMITER ;
'@
    Invoke-MySql -Port $port -User tax_perf -Password $appPassword `
        -Database 'tax_demo' -Sql $datasetSql | Out-Null

    $queries = [ordered]@{
        'login' = "SELECT u.id, u.username, u.display_name, u.status, u.password_hash FROM sys_user u LEFT JOIN sys_user_role ur ON ur.user_id=u.id LEFT JOIN sys_role r ON r.id=ur.role_id WHERE u.username='clerk1' AND u.status='ACTIVE' AND u.deleted=0"
        'taxpayer_search' = "SELECT id, taxpayer_code, taxpayer_name, taxpayer_type, registration_status FROM taxpayer WHERE deleted=0 AND (taxpayer_code LIKE '%PERF-0999%' OR taxpayer_name LIKE '%PERF-0999%' OR contact_name LIKE '%PERF-0999%' OR contact_phone LIKE '%PERF-0999%') ORDER BY id DESC LIMIT 20"
        'clerk_declaration_list' = "SELECT d.id, d.declaration_no, d.status, d.created_at FROM tax_declaration d WHERE d.deleted=0 AND d.created_by=2 ORDER BY d.id DESC LIMIT 20"
        'status_filter' = "SELECT d.id, d.declaration_no, d.status, d.created_at FROM tax_declaration d WHERE d.deleted=0 AND d.status='PENDING_REVIEW' ORDER BY d.id DESC LIMIT 20"
        'pending_review_list' = "SELECT d.id, d.declaration_no, d.submitted_at FROM tax_declaration d WHERE d.deleted=0 AND d.status='PENDING_REVIEW' ORDER BY d.submitted_at ASC, d.id ASC LIMIT 20"
        'duplicate_check' = "SELECT COUNT(*) AS cnt FROM tax_declaration WHERE deleted=0 AND taxpayer_id=1000 AND declaration_type_id=1 AND status IN ('PENDING_REVIEW','APPROVED') AND period_start <= '2026-01-31' AND period_end >= '2026-01-01'"
        'statistics_global' = "SELECT 'STATUS' kind, status group_key, NULL period_year, NULL period_month, COUNT(*) cnt, COALESCE(SUM(CASE WHEN status <> 'WITHDRAWN' THEN declared_amount ELSE 0 END),0) amount FROM tax_declaration WHERE deleted=0 GROUP BY status UNION ALL SELECT 'TYPE', dt.type_name, NULL, NULL, COUNT(*), COALESCE(SUM(d.declared_amount),0) FROM tax_declaration d JOIN declaration_type dt ON dt.id=d.declaration_type_id WHERE d.deleted=0 AND d.status <> 'WITHDRAWN' GROUP BY dt.id,dt.type_name UNION ALL SELECT 'TAXPAYER_TYPE', t.taxpayer_type, NULL, NULL, COUNT(*), COALESCE(SUM(d.declared_amount),0) FROM tax_declaration d JOIN taxpayer t ON t.id=d.taxpayer_id WHERE d.deleted=0 AND d.status <> 'WITHDRAWN' GROUP BY t.taxpayer_type UNION ALL SELECT 'MONTH', '', EXTRACT(YEAR FROM created_at), EXTRACT(MONTH FROM created_at), COUNT(*), COALESCE(SUM(declared_amount),0) FROM tax_declaration WHERE deleted=0 AND created_at >= '2026-01-01 00:00:00' GROUP BY EXTRACT(YEAR FROM created_at),EXTRACT(MONTH FROM created_at)"
        'statistics_clerk' = "SELECT 'STATUS' kind, status group_key, NULL period_year, NULL period_month, COUNT(*) cnt, COALESCE(SUM(CASE WHEN status <> 'WITHDRAWN' THEN declared_amount ELSE 0 END),0) amount FROM tax_declaration WHERE deleted=0 AND created_by=2 GROUP BY status UNION ALL SELECT 'TYPE', dt.type_name, NULL, NULL, COUNT(*), COALESCE(SUM(d.declared_amount),0) FROM tax_declaration d JOIN declaration_type dt ON dt.id=d.declaration_type_id WHERE d.deleted=0 AND d.status <> 'WITHDRAWN' AND d.created_by=2 GROUP BY dt.id,dt.type_name UNION ALL SELECT 'TAXPAYER_TYPE', t.taxpayer_type, NULL, NULL, COUNT(*), COALESCE(SUM(d.declared_amount),0) FROM tax_declaration d JOIN taxpayer t ON t.id=d.taxpayer_id WHERE d.deleted=0 AND d.status <> 'WITHDRAWN' AND d.created_by=2 GROUP BY t.taxpayer_type UNION ALL SELECT 'MONTH', '', EXTRACT(YEAR FROM created_at), EXTRACT(MONTH FROM created_at), COUNT(*), COALESCE(SUM(declared_amount),0) FROM tax_declaration WHERE deleted=0 AND created_at >= '2026-01-01 00:00:00' AND created_by=2 GROUP BY EXTRACT(YEAR FROM created_at),EXTRACT(MONTH FROM created_at)"
        'csv_export_range' = "SELECT d.id, d.declaration_no, d.taxpayer_name_snapshot, d.declared_amount FROM tax_declaration d WHERE d.deleted=0 AND d.period_end >= '2026-09-01' AND d.period_start <= '2026-10-31' ORDER BY d.id DESC LIMIT 5000"
    }
    $newIndexes = @(
        'idx_declaration_pending_review'
    )

    $statisticsIndexHintSql = switch ($StatisticsIndexHint) {
        'ignore-pending-review' {
            'IGNORE INDEX (idx_declaration_pending_review)'
        }
        'ignore-pending-review-and-taxpayer-period' {
            'IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)'
        }
        default { '' }
    }
    function Add-StatisticsIndexHint {
        param([string]$Sql)
        if (-not $statisticsIndexHintSql) {
            return $Sql
        }
        $hinted = $Sql
        $hinted = $hinted.Replace('FROM tax_declaration WHERE',
            "FROM tax_declaration $statisticsIndexHintSql WHERE")
        $hinted = $hinted.Replace('FROM tax_declaration d ',
            "FROM tax_declaration d $statisticsIndexHintSql ")
        return $hinted
    }
    function Invoke-BenchmarkPhase {
        param([string]$Phase)
        $explain = [ordered]@{}
        foreach ($name in $queries.Keys) {
            $executionQuery = $queries[$name]
            if ($Phase -eq 'indexed' -and $name -eq 'pending_review_list') {
                $executionQuery = $executionQuery.Replace(
                    'SELECT d.id',
                    'SELECT /*+ INDEX(d idx_declaration_pending_review) */ d.id')
            }
            if ($Phase -eq 'indexed' -and $name -like 'statistics_*') {
                $executionQuery = Add-StatisticsIndexHint -Sql $executionQuery
            }
            $queryText = $executionQuery.Replace("'", "''")
            $warmup = if ($name -like 'statistics_*') { 1 } else { 3 }
            $samples = if ($name -like 'statistics_*') { 9 } else { 15 }
            $procedureSql = "SET @perf_phase='$Phase'; CALL perf_sample('$name', '$queryText', $warmup, $samples);"
            Invoke-MySql -Port $port -User tax_perf -Password $appPassword `
                -Database 'tax_demo' -Sql $procedureSql | Out-Null
            $explain[$name] = Invoke-MySql -Port $port -User tax_perf `
                -Password $appPassword -Database 'tax_demo' `
                -Sql ("EXPLAIN ANALYZE " + $executionQuery)
        }
        return $explain
    }

    Invoke-MySql -Port $port -User tax_perf -Password $appPassword -Database 'tax_demo' `
        -Sql ("ALTER TABLE tax_declaration " +
            (($newIndexes | ForEach-Object { "DROP INDEX $_" }) -join ', ') + '; ANALYZE TABLE tax_declaration;') | Out-Null
    foreach ($name in @('baseline', 'indexed')) {
        Invoke-MySql -Port $port -User root -Sql "FLUSH TABLES;" | Out-Null
        $explain = Invoke-BenchmarkPhase -Phase $name
        Set-Variable -Name ("explain_" + $name) -Value $explain
        if ($name -eq 'baseline') {
            Invoke-MySql -Port $port -User tax_perf -Password $appPassword `
                -Database 'tax_demo' -Sql (
                    "ALTER TABLE tax_declaration " +
                    (($newIndexes | ForEach-Object {
                        switch ($_) {
                            'idx_declaration_pending_review' { 'ADD INDEX idx_declaration_pending_review (deleted,status,submitted_at,id)' }
                        }
                    }) -join ', ') + '; ANALYZE TABLE tax_declaration;'
                ) | Out-Null
        }
    }

    $sampleRows = Invoke-MySql -Port $port -User tax_perf -Password $appPassword `
        -Database 'tax_demo' `
        -Sql "SELECT phase,query_name,sample_ms FROM perf_results ORDER BY id" `
        -ErrorAction Stop
    $metrics = [ordered]@{}
    foreach ($phase in @('baseline', 'indexed')) {
        $metrics[$phase] = [ordered]@{}
    }
    foreach ($line in ($sampleRows -split "`r?`n")) {
        if (-not $line.Trim()) { continue }
        $parts = $line -split "`t"
        $phase = $parts[0]
        $name = $parts[1]
        $value = [double]::Parse($parts[2], [Globalization.CultureInfo]::InvariantCulture)
        if (-not $metrics[$phase].Contains($name)) {
            $metrics[$phase][$name] = New-Object System.Collections.Generic.List[double]
        }
        $metrics[$phase][$name].Add($value)
    }
    $summaryQueries = [ordered]@{}
    foreach ($name in $queries.Keys) {
        $summaryQueries[$name] = [ordered]@{}
        foreach ($phase in @('baseline', 'indexed')) {
            $values = @($metrics[$phase][$name] | Sort-Object)
            $count = $values.Count
            $medianIndex = [int][Math]::Floor(($count - 1) * 0.5)
            $p95Index = [Math]::Min($count - 1, [int][Math]::Ceiling($count * 0.95) - 1)
            $summaryQueries[$name][$phase] = [ordered]@{
                samples = $count
                median_ms = [Math]::Round($values[$medianIndex], 3)
                p95_ms = [Math]::Round($values[$p95Index], 3)
                samples_ms = @($values | ForEach-Object { [Math]::Round($_, 3) })
            }
        }
    }

    $rowCounts = Invoke-MySql -Port $port -User tax_perf -Password $appPassword `
        -Database 'tax_demo' `
        -Sql ("SELECT JSON_OBJECT('taxpayers',(SELECT COUNT(*) FROM taxpayer)," +
            "'declarations',(SELECT COUNT(*) FROM tax_declaration)," +
            "'users',(SELECT COUNT(*) FROM sys_user));")
    $serverInfo = Invoke-MySql -Port $port -User tax_perf -Password $appPassword `
        -Database 'tax_demo' `
        -Sql ("SELECT JSON_OBJECT('version',VERSION()," +
            "'innodb_buffer_pool_size',@@innodb_buffer_pool_size," +
            "'transaction_isolation',@@transaction_isolation);")
    $indexRows = Invoke-MySql -Port $port -User tax_perf -Password $appPassword `
        -Database 'tax_demo' `
        -Sql ("SELECT INDEX_NAME,GROUP_CONCAT(COLUMN_NAME ORDER BY SEQ_IN_INDEX) " +
            "FROM information_schema.statistics WHERE table_schema='tax_demo' " +
            "AND table_name='tax_declaration' GROUP BY INDEX_NAME ORDER BY INDEX_NAME;")
    $indexList = @()
    foreach ($line in ($indexRows -split "`r?`n")) {
        if (-not $line.Trim()) { continue }
        $parts = $line -split "`t"
        $indexList += [ordered]@{ name = $parts[0]; columns = @($parts[1] -split ',') }
    }

    $result = [ordered]@{
        generated_at = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ssK')
        mysql = ($serverInfo | ConvertFrom-Json)
        dataset = ($rowCounts | ConvertFrom-Json)
        cache_state = [ordered]@{
            mode = 'warm'
            warmup_queries = 'statistics=1; other=3'
            command = 'FLUSH TABLES before each phase; InnoDB buffer pool warmed by warmup'
        }
        query_count = [ordered]@{
            before_application_statistics = 5
            after_application_statistics = 1
        }
        statistics_index_hint = $StatisticsIndexHint
        measurements = $summaryQueries
        explain_analyze = [ordered]@{
            baseline = $explain_baseline
            indexed = $explain_indexed
        }
        indexes_after = $indexList
    }
    $json = $result | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText($OutputFile, $json + [Environment]::NewLine,
        (New-Object System.Text.UTF8Encoding($false)))

    Write-Output "MySQL performance test PASSED. Raw summary: $OutputFile"
} finally {
    $resolvedRunRoot = [System.IO.Path]::GetFullPath($runRoot)
    if ($server -and -not $server.HasExited) {
        Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
        $server.WaitForExit(10000) | Out-Null
    }
    # Some MySQL 8 Windows launches leave a child process using the temporary
    # data directory. Match the exact run root before removing it.
    $runMysqld = Get-CimInstance Win32_Process |
        Where-Object {
            $_.Name -eq 'mysqld.exe' -and $_.CommandLine -and
            $_.CommandLine.IndexOf($resolvedRunRoot,
                [System.StringComparison]::OrdinalIgnoreCase) -ge 0
        }
    foreach ($process in $runMysqld) {
        Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Milliseconds 700
    $expectedPrefix = [System.IO.Path]::GetFullPath(
        (Join-Path $ProjectRoot '.work')) + [System.IO.Path]::DirectorySeparatorChar
    if ($resolvedRunRoot.StartsWith($expectedPrefix,
            [System.StringComparison]::OrdinalIgnoreCase) -and
            (Test-Path -LiteralPath $resolvedRunRoot)) {
        Remove-Item -LiteralPath $resolvedRunRoot -Recurse -Force `
            -ErrorAction SilentlyContinue
    }
}
