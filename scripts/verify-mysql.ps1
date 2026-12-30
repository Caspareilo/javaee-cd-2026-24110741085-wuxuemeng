param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$MySqlHome = ''
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
if (-not $MySqlHome) {
    $MySqlHome = Join-Path $ProjectRoot '.work\mysql8\mysql-8.0.46-winx64'
}
$MySqlHome = (Resolve-Path -LiteralPath $MySqlHome).Path
$mysqld = Join-Path $MySqlHome 'bin\mysqld.exe'
$mysql = Join-Path $MySqlHome 'bin\mysql.exe'
$mysqladmin = Join-Path $MySqlHome 'bin\mysqladmin.exe'
foreach ($binary in @($mysqld, $mysql, $mysqladmin)) {
    if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) {
        throw "MySQL 8 binary not found: $binary"
    }
}

$versionOutput = (& $mysqld --version) -join ' '
if ($LASTEXITCODE -ne 0 -or $versionOutput -notmatch 'Ver 8\.0\.') {
    throw "This verification requires a native MySQL 8.0 instance: $versionOutput"
}
$mysqlVersion = [regex]::Match($versionOutput, 'Ver (8\.0\.\d+)').Groups[1].Value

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
        [string]$User = 'root',
        [string]$Password = '',
        [string]$Database = ''
    )
    $arguments = @('--protocol=TCP', '--host=127.0.0.1', "--port=$Port",
        "--user=$User", '--default-character-set=utf8mb4')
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
    try {
        $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($Sql)
        $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
        $process.StandardInput.BaseStream.Flush()
        $process.StandardInput.Close()
    } catch {
        $earlyError = $process.StandardError.ReadToEnd()
        throw "MySQL client could not accept input: $earlyError"
    }
    $stdout = $process.StandardOutput.ReadToEnd()
    $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) {
        throw "MySQL command failed (exit $($process.ExitCode)): $stderr"
    }
    return $stdout.Trim()
}

function Wait-MySql {
    param([int]$Port, [System.Diagnostics.Process]$Process)
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'SilentlyContinue'
    for ($attempt = 0; $attempt -lt 60; $attempt++) {
        if ($Process.HasExited) {
            $ErrorActionPreference = $previousPreference
            throw "Temporary MySQL exited during startup (code $($Process.ExitCode))."
        }
        & $mysqladmin --protocol=TCP --host=127.0.0.1 "--port=$Port" `
            --user=root --connect-timeout=1 ping 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $ErrorActionPreference = $previousPreference
            return
        }
        Start-Sleep -Milliseconds 500
    }
    $ErrorActionPreference = $previousPreference
    throw 'Temporary MySQL instance did not become ready.'
}

function Invoke-Probe {
    param(
        [string]$Classpath,
        [string]$DbUrl = '',
        [string]$Username = '',
        [string]$Password = '',
        [string]$EnvUrl = '',
        [string]$EnvUsername = '',
        [string]$EnvPassword = '',
        [bool]$ExpectSuccess
    )
    $oldValues = @{}
    $names = @('PROBE_SYSTEM_URL', 'PROBE_SYSTEM_USERNAME', 'PROBE_SYSTEM_PASSWORD',
        'PROBE_SYSTEM_DRIVER', 'TAX_DB_URL', 'TAX_DB_USERNAME', 'TAX_DB_PASSWORD',
        'TAX_DB_DRIVER')
    foreach ($name in $names) {
        $oldValues[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
        [Environment]::SetEnvironmentVariable($name, $null, 'Process')
    }
    try {
        [Environment]::SetEnvironmentVariable('PROBE_SYSTEM_URL', $DbUrl, 'Process')
        [Environment]::SetEnvironmentVariable('PROBE_SYSTEM_USERNAME', $Username, 'Process')
        [Environment]::SetEnvironmentVariable('PROBE_SYSTEM_PASSWORD', $Password, 'Process')
        [Environment]::SetEnvironmentVariable('PROBE_SYSTEM_DRIVER',
            'com.mysql.cj.jdbc.Driver', 'Process')
        [Environment]::SetEnvironmentVariable('TAX_DB_URL', $EnvUrl, 'Process')
        [Environment]::SetEnvironmentVariable('TAX_DB_USERNAME', $EnvUsername, 'Process')
        [Environment]::SetEnvironmentVariable('TAX_DB_PASSWORD', $EnvPassword, 'Process')
        [Environment]::SetEnvironmentVariable('TAX_DB_DRIVER',
            'com.mysql.cj.jdbc.Driver', 'Process')
        $previousPreference = $ErrorActionPreference
        $ErrorActionPreference = 'SilentlyContinue'
        & java -cp $Classpath com.example.tax.support.DbConfigurationProbe 2>$null | Out-Null
        $probeExit = $LASTEXITCODE
        $ErrorActionPreference = $previousPreference
        $ok = $probeExit -eq 0
        if ($ok -ne $ExpectSuccess) {
            throw "Credential precedence probe expected success=$ExpectSuccess but got $ok"
        }
    } finally {
        foreach ($name in $names) {
            [Environment]::SetEnvironmentVariable($name, $oldValues[$name], 'Process')
        }
    }
}

$listener = New-Object System.Net.Sockets.TcpListener(
    [System.Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
$listener.Stop()

$runId = [Guid]::NewGuid().ToString('N')
$runRoot = Join-Path $ProjectRoot ".work\mysql-native-$runId"
$dataDirectory = Join-Path $runRoot 'data'
$logPath = Join-Path $runRoot 'mysqld-error.log'
$passwordFileDirectory = Join-Path $runRoot 'db-files'
$fileClasspath = Join-Path $runRoot 'file-classpath'
$emptyClasspath = Join-Path $runRoot 'empty-classpath'
$dependencyFile = Join-Path $runRoot 'dependencies.txt'
New-Item -ItemType Directory -Force -Path $dataDirectory, $passwordFileDirectory,
    $fileClasspath, $emptyClasspath | Out-Null

$rootPassword = New-RandomPassword
$appPassword = New-RandomPassword
$server = $null
$rootReady = $false

try {
    & $mysqld --no-defaults --initialize-insecure "--basedir=$MySqlHome" `
        "--datadir=$dataDirectory" "--log-error=$logPath"
    if ($LASTEXITCODE -ne 0) {
        throw 'Failed to initialise the isolated MySQL 8 data directory.'
    }

    $serverArguments = "--no-defaults `"--basedir=$MySqlHome`" `"--datadir=$dataDirectory`" " +
        "--port=$port --bind-address=127.0.0.1 --mysqlx=0 " +
        "`"--log-error=$logPath`" --skip-log-bin"
    $server = Start-Process -FilePath $mysqld -WindowStyle Hidden -PassThru `
        -ArgumentList $serverArguments
    Wait-MySql -Port $port -Process $server

    Invoke-MySql -Port $port -Sql (
        "ALTER USER 'root'@'localhost' IDENTIFIED BY '$rootPassword';"
    ) | Out-Null
    $rootReady = $true
    Invoke-MySql -Port $port -User root -Password $rootPassword -Sql (
        "CREATE USER 'tax_app'@'127.0.0.1' IDENTIFIED BY '$appPassword';"
    ) | Out-Null

    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $schema = [System.IO.File]::ReadAllText(
        (Join-Path $ProjectRoot 'db\schema.sql'), $utf8)
    $seed = [System.IO.File]::ReadAllText(
        (Join-Path $ProjectRoot 'db\seed-demo.sql'), $utf8)
    Invoke-MySql -Port $port -User root -Password $rootPassword -Sql $schema | Out-Null
    Invoke-MySql -Port $port -User root -Password $rootPassword `
        -Database 'tax_demo' -Sql $seed | Out-Null

    Invoke-MySql -Port $port -User root -Password $rootPassword `
        -Database 'tax_demo' -Sql 'ALTER TABLE declaration_review DROP COLUMN reject_count' |
        Out-Null
    $migration = [System.IO.File]::ReadAllText(
        (Join-Path $ProjectRoot 'db\migrations\20261230-add-declaration-review-reject-count.sql'),
        $utf8)
    Invoke-MySql -Port $port -User root -Password $rootPassword `
        -Database 'tax_demo' -Sql $migration | Out-Null
    Invoke-MySql -Port $port -User root -Password $rootPassword `
        -Database 'tax_demo' -Sql $migration | Out-Null
    $migrationState = Invoke-MySql -Port $port -User root -Password $rootPassword `
        -Database 'tax_demo' -Sql (
            "SELECT 'MIGRATION_OK' WHERE " +
            "(SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='tax_demo' " +
            "AND table_name='declaration_review' AND column_name='reject_count') = 1 " +
            "AND (SELECT GROUP_CONCAT(CONCAT(id, ':', reject_count) ORDER BY id) " +
            "FROM declaration_review) = '1:1,2:0,3:0,4:0,5:0,6:1,7:1';"
        )
    if ($migrationState -notmatch 'MIGRATION_OK') {
        throw 'Legacy schema migration did not add or backfill reject_count correctly.'
    }

    Invoke-MySql -Port $port -User root -Password $rootPassword -Sql (
        "GRANT SELECT, INSERT, UPDATE, DELETE ON tax_demo.* TO 'tax_app'@'127.0.0.1'; FLUSH PRIVILEGES;"
    ) | Out-Null

    $jdbcUrl = "jdbc:mysql://127.0.0.1:$port/tax_demo?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai&useSSL=false&allowPublicKeyRetrieval=true"
    $invalidUrl = 'jdbc:mysql://127.0.0.1:1/tax_demo?connectTimeout=500'

    & mvn -q test-compile dependency:build-classpath "-Dmdep.outputFile=$dependencyFile"
    if ($LASTEXITCODE -ne 0) {
        throw 'Maven dependency classpath generation failed.'
    }
    $dependencies = (Get-Content -LiteralPath $dependencyFile -Raw).Trim()
    $baseClasspath = @(
        (Join-Path $ProjectRoot 'target\test-classes'),
        (Join-Path $ProjectRoot 'target\classes'), $dependencies
    ) -join ';'

    $propertiesText = @(
        "db.url=$jdbcUrl", 'db.username=tax_app', "db.password=$appPassword",
        'db.driver=com.mysql.cj.jdbc.Driver', 'db.pool.maximum=2', 'db.pool.minimum=1'
    ) -join [Environment]::NewLine
    Set-Content -LiteralPath (Join-Path $fileClasspath 'db.properties') `
        -Value $propertiesText -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $emptyClasspath 'db.properties') `
        -Value 'db.url=jdbc:mysql://127.0.0.1:1/not_used?connectTimeout=500' `
        -Encoding ASCII

    Invoke-Probe -Classpath "$fileClasspath;$baseClasspath" -ExpectSuccess $true
    Invoke-Probe -Classpath "$emptyClasspath;$baseClasspath" -EnvUrl $jdbcUrl `
        -EnvUsername 'tax_app' -EnvPassword $appPassword -ExpectSuccess $true
    Invoke-Probe -Classpath "$fileClasspath;$baseClasspath" -EnvUrl $invalidUrl `
        -EnvUsername 'tax_app' -EnvPassword 'wrong' -ExpectSuccess $false
    Invoke-Probe -Classpath "$emptyClasspath;$baseClasspath" -DbUrl $jdbcUrl `
        -Username 'tax_app' -Password $appPassword -EnvUrl $invalidUrl `
        -EnvUsername 'tax_app' -EnvPassword 'wrong' -ExpectSuccess $true

    $env:TAX_DB_URL = $jdbcUrl
    $env:TAX_DB_USERNAME = 'tax_app'
    $env:TAX_DB_PASSWORD = $appPassword
    $env:TAX_DB_DRIVER = 'com.mysql.cj.jdbc.Driver'
    & mvn -q -Pmysql-it '-Dtest=MySqlIntegrationIT' test
    if ($LASTEXITCODE -ne 0) {
        throw 'Native MySQL integration tests failed.'
    }

    Write-Output 'Native MySQL 8 verification PASSED.'
    Write-Output "Version: $mysqlVersion | Schema/seed: PASS | Legacy-migration: PASS | db.properties: PASS | TAX_DB_*: PASS | JVM > environment > file: PASS | Integration: 1/1"
} finally {
    foreach ($name in @('TAX_DB_URL', 'TAX_DB_USERNAME', 'TAX_DB_PASSWORD',
        'TAX_DB_DRIVER')) {
        Remove-Item -LiteralPath ("Env:" + $name) -ErrorAction SilentlyContinue
    }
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
