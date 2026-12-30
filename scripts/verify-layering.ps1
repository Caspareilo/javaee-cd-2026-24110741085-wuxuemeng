param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
$actionPath = Join-Path $ProjectRoot 'src\main\java\com\example\tax\action'
$failures = New-Object System.Collections.Generic.List[string]

if (-not (Test-Path -LiteralPath $actionPath -PathType Container)) {
    Write-Host 'Layering check FAILED:' -ForegroundColor Red
    Write-Host " - Action package not found: $actionPath" -ForegroundColor Red
    exit 1
}

$forbidden = @(
    'Db.getConnection',
    'PreparedStatement',
    'java.sql.Connection',
    'auditService.record'
)
$actionFiles = Get-ChildItem -LiteralPath $actionPath -Recurse -File -Filter '*.java'

foreach ($token in $forbidden) {
    $hits = @($actionFiles | Select-String -SimpleMatch $token)
    if ($hits.Count -gt 0) {
        $failures.Add("Forbidden token '$token' found in $($hits.Count) action line(s).")
        foreach ($hit in $hits) {
            $relative = $hit.Path.Substring($ProjectRoot.Length + 1)
            Write-Host " - $relative`:$($hit.LineNumber): $($hit.Line.Trim())" -ForegroundColor Red
        }
    } else {
        Write-Host "CHECK $token : 0 matches in $($actionFiles.Count) action files" -ForegroundColor Green
    }
}

if ($failures.Count -gt 0) {
    Write-Host 'Layering check FAILED:' -ForegroundColor Red
    $failures | ForEach-Object { Write-Host " - $_" -ForegroundColor Red }
    exit 1
}

Write-Host 'Layering check PASSED.' -ForegroundColor Green
Write-Host 'Action package: no Db.getConnection, PreparedStatement, java.sql.Connection, auditService.record'
