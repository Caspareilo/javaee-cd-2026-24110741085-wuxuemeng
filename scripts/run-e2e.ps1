param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$MySqlHome = '',
    [string]$TomcatHome = '',
    [string]$ProjectName = '',
    [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
if (-not $MySqlHome) {
    $MySqlHome = Join-Path $ProjectRoot '.work\mysql8\mysql-8.0.46-winx64'
}
if (-not $TomcatHome) {
    $TomcatHome = Join-Path $ProjectRoot 'apache-tomcat-9.0.123'
}
$MySqlHome = (Resolve-Path -LiteralPath $MySqlHome).Path
$TomcatHome = (Resolve-Path -LiteralPath $TomcatHome).Path
if (-not (Test-Path -LiteralPath (Join-Path $TomcatHome 'bin\bootstrap.jar'))) {
    $nestedTomcat = Get-ChildItem -LiteralPath $TomcatHome -Directory |
        Where-Object {
            Test-Path -LiteralPath (Join-Path $_.FullName 'bin\bootstrap.jar')
        } | Select-Object -First 1
    if ($nestedTomcat) {
        $TomcatHome = $nestedTomcat.FullName
    }
}
$mysqld = Join-Path $MySqlHome 'bin\mysqld.exe'
$mysql = Join-Path $MySqlHome 'bin\mysql.exe'
$mysqladmin = Join-Path $MySqlHome 'bin\mysqladmin.exe'

function Get-FreePort {
    $listener = New-Object System.Net.Sockets.TcpListener(
        [System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
    $listener.Stop()
    return $port
}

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
    param([string]$Sql, [int]$Port, [string]$User, [string]$Password = '')
    $arguments = @('--protocol=TCP', '--host=127.0.0.1', "--port=$Port",
        "--user=$User", '--default-character-set=utf8mb4')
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
        throw "MySQL command failed (exit $($process.ExitCode)): $stderr"
    }
    return $stdout.Trim()
}

function Wait-TcpPort {
    param([int]$Port)
    for ($attempt = 0; $attempt -lt 90; $attempt++) {
        $client = New-Object System.Net.Sockets.TcpClient
        try {
            $pending = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
            if ($pending.AsyncWaitHandle.WaitOne(300) -and $client.Connected) {
                return $true
            }
        } catch {
            # The listener is not ready yet.
        } finally {
            $client.Dispose()
        }
        Start-Sleep -Milliseconds 500
    }
    return $false
}

$mysqlPort = Get-FreePort
$appPort = Get-FreePort
$shutdownPort = Get-FreePort
$runId = [Guid]::NewGuid().ToString('N')
$runRoot = Join-Path $ProjectRoot ".work\e2e-$runId"
$mysqlData = Join-Path $runRoot 'mysql-data'
$mysqlLog = Join-Path $runRoot 'mysql-error.log'
$catalinaBase = Join-Path $runRoot 'tomcat-base'
$tomcatOut = Join-Path $runRoot 'tomcat-stdout.log'
$tomcatErr = Join-Path $runRoot 'tomcat-stderr.log'
New-Item -ItemType Directory -Force -Path $mysqlData, $catalinaBase | Out-Null

$appPassword = New-RandomPassword
$mysqlProcess = $null
$tomcatProcess = $null
try {
    & $mysqld --no-defaults --initialize-insecure "--basedir=$MySqlHome" `
        "--datadir=$mysqlData" "--log-error=$mysqlLog"
    if ($LASTEXITCODE -ne 0) {
        throw 'Failed to initialise the E2E MySQL data directory.'
    }
    $mysqlArguments = "--no-defaults `"--basedir=$MySqlHome`" `"--datadir=$mysqlData`" " +
        "--port=$mysqlPort --bind-address=127.0.0.1 --mysqlx=0 " +
        "`"--log-error=$mysqlLog`" --skip-log-bin"
    $mysqlProcess = Start-Process -FilePath $mysqld -WindowStyle Hidden -PassThru `
        -ArgumentList $mysqlArguments
    if (-not (Wait-TcpPort -Port $mysqlPort)) {
        throw 'E2E MySQL instance did not become ready.'
    }
    Invoke-MySql -Port $mysqlPort -User root -Sql (
        "CREATE USER 'tax_e2e'@'127.0.0.1' IDENTIFIED BY '$appPassword';"
    ) | Out-Null
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $schema = [System.IO.File]::ReadAllText(
        (Join-Path $ProjectRoot 'db\schema.sql'), $utf8)
    $seed = [System.IO.File]::ReadAllText(
        (Join-Path $ProjectRoot 'db\seed-demo.sql'), $utf8)
    Invoke-MySql -Port $mysqlPort -User root -Sql $schema | Out-Null
    Invoke-MySql -Port $mysqlPort -User root -Sql (
        "USE tax_demo; " + $seed
    ) | Out-Null
    Invoke-MySql -Port $mysqlPort -User root -Sql (
        "GRANT SELECT, INSERT, UPDATE, DELETE ON tax_demo.* TO 'tax_e2e'@'127.0.0.1'; FLUSH PRIVILEGES;"
    ) | Out-Null

    if (-not $SkipBuild) {
        & mvn -q clean package
        if ($LASTEXITCODE -ne 0) {
            throw 'Maven package failed before browser tests.'
        }
    }

    Copy-Item -LiteralPath (Join-Path $TomcatHome 'conf') `
        -Destination (Join-Path $catalinaBase 'conf') -Recurse
    foreach ($directory in @('logs', 'temp', 'webapps', 'work')) {
        New-Item -ItemType Directory -Force -Path (Join-Path $catalinaBase $directory) |
            Out-Null
    }
    $serverXmlPath = Join-Path $catalinaBase 'conf\server.xml'
    $serverXml = [System.IO.File]::ReadAllText($serverXmlPath, $utf8)
    $serverXml = $serverXml.Replace('port="8080"', "port=`"$appPort`"")
    $serverXml = $serverXml.Replace('port="8005"', "port=`"$shutdownPort`"")
    $serverXml = $serverXml.Replace('port="8009"', 'port="-1"')
    [System.IO.File]::WriteAllText($serverXmlPath, $serverXml, $utf8)
    Copy-Item -LiteralPath (Join-Path $ProjectRoot 'target\tax-business-system.war') `
        -Destination (Join-Path $catalinaBase 'webapps\ROOT.war')

    $env:CATALINA_HOME = $TomcatHome
    $env:CATALINA_BASE = $catalinaBase
    $env:TAX_DB_URL = "jdbc:mysql://127.0.0.1:$mysqlPort/tax_demo?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai&useSSL=false&allowPublicKeyRetrieval=true"
    $env:TAX_DB_USERNAME = 'tax_e2e'
    $env:TAX_DB_PASSWORD = $appPassword
    $env:TAX_DB_DRIVER = 'com.mysql.cj.jdbc.Driver'
    $catalina = Join-Path $TomcatHome 'bin\catalina.bat'
    $tomcatProcess = Start-Process -FilePath 'cmd.exe' -WindowStyle Hidden `
        -PassThru -RedirectStandardOutput $tomcatOut -RedirectStandardError $tomcatErr `
        -ArgumentList "/c `"`"$catalina`" run`""

    $ready = $false
    for ($attempt = 0; $attempt -lt 120; $attempt++) {
        try {
            $response = Invoke-WebRequest -UseBasicParsing -Method Get `
                -Uri "http://127.0.0.1:$appPort/auth/login.action" -TimeoutSec 2
            if ($response.StatusCode -eq 200) {
                $ready = $true
                break
            }
        } catch {
            if ($tomcatProcess.HasExited) {
                break
            }
            Start-Sleep -Milliseconds 500
        }
    }
    if (-not $ready) {
        throw "Tomcat E2E instance did not become ready. Check $tomcatErr"
    }

    $e2eDirectory = Join-Path $ProjectRoot 'e2e'
    if (-not (Test-Path -LiteralPath (Join-Path $e2eDirectory 'node_modules'))) {
        & npm.cmd --prefix $e2eDirectory install
        if ($LASTEXITCODE -ne 0) {
            throw 'npm install failed for the E2E suite.'
        }
    }
    $env:E2E_BASE_URL = "http://127.0.0.1:$appPort"
    if ($ProjectName) {
        & npm.cmd --prefix $e2eDirectory test -- --project $ProjectName
    } else {
        & npm.cmd --prefix $e2eDirectory test
    }
    if ($LASTEXITCODE -ne 0) {
        throw 'Playwright browser matrix failed.'
    }
    Write-Output 'Cross-browser E2E matrix PASSED.'

    $runtimeLogText = ''
    foreach ($logFile in @($tomcatOut, $tomcatErr, $mysqlLog)) {
        if (Test-Path -LiteralPath $logFile) {
            $stream = [System.IO.FileStream]::new(
                $logFile, [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
            try {
                $reader = New-Object System.IO.StreamReader($stream, $utf8, $true)
                try {
                    $runtimeLogText += $reader.ReadToEnd()
                } finally {
                    $reader.Dispose()
                }
            } finally {
                $stream.Dispose()
            }
        }
    }
    foreach ($forbidden in @('Admin@123', 'Clerk@123', 'Reviewer@123',
        'Analyst@123', $appPassword)) {
        if ($runtimeLogText.Contains($forbidden)) {
            throw 'Sensitive credential text was found in local runtime logs.'
        }
    }
    Write-Output 'Runtime log sensitive-value check PASSED.'
} finally {
    if ($tomcatProcess -and -not $tomcatProcess.HasExited) {
        & taskkill.exe /PID $tomcatProcess.Id /T /F 2>$null | Out-Null
    }
    if ($mysqlProcess -and -not $mysqlProcess.HasExited) {
        Stop-Process -Id $mysqlProcess.Id -Force -ErrorAction SilentlyContinue
    }
    $resolvedRunRoot = [System.IO.Path]::GetFullPath($runRoot)
    $runMysqld = Get-CimInstance Win32_Process |
        Where-Object {
            $_.Name -eq 'mysqld.exe' -and $_.CommandLine -and
            $_.CommandLine.IndexOf($resolvedRunRoot,
                [System.StringComparison]::OrdinalIgnoreCase) -ge 0
        }
    foreach ($process in $runMysqld) {
        Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
    }
    foreach ($name in @('CATALINA_HOME', 'CATALINA_BASE', 'TAX_DB_URL',
        'TAX_DB_USERNAME', 'TAX_DB_PASSWORD', 'TAX_DB_DRIVER', 'E2E_BASE_URL')) {
        Remove-Item -LiteralPath ("Env:" + $name) -ErrorAction SilentlyContinue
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
