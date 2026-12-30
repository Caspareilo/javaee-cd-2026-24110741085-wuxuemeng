param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
$failures = New-Object System.Collections.Generic.List[string]
$checks = 0

function Add-Failure {
    param([string]$Message)
    $failures.Add($Message)
}

function Read-ProjectText {
    param([string]$RelativePath)
    $path = Join-Path $ProjectRoot $RelativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        Add-Failure "Missing file: $RelativePath"
        return ''
    }
    return Get-Content -LiteralPath $path -Raw -Encoding UTF8
}

function Assert-Check {
    param([string]$Label, [bool]$Condition, [string]$Detail)
    $script:checks++
    if ($Condition) {
        Write-Host "CHECK $Label : PASS ($Detail)" -ForegroundColor Green
    } else {
        Write-Host "CHECK $Label : FAIL ($Detail)" -ForegroundColor Red
        Add-Failure "$Label - $Detail"
    }
}

$pom = Read-ProjectText 'pom.xml'
Assert-Check 'pom.struts.version' ($pom -match '<struts\.version>\s*6\.13\.0\s*</struts\.version>') 'expected 6.13.0'
Assert-Check 'pom.ognl.version' ($pom -match '<ognl\.version>\s*3\.3\.6\s*</ognl\.version>') 'expected 3.3.6'

$surefireDir = Join-Path $ProjectRoot 'target\surefire-reports'
$totalTests = 0
$totalBad = 0
$reportCount = 0
if (Test-Path -LiteralPath $surefireDir -PathType Container) {
    # Native MySQL verification runs MySqlIntegrationIT under a separate Maven
    # profile and leaves its report in the same directory. It is a专项 test,
    # not part of the standard 46-test Java regression reported by README docs.
    $xmlFiles = Get-ChildItem -LiteralPath $surefireDir -Filter 'TEST-*.xml' -File |
        Where-Object {
            $_.Name -ne 'TEST-com.example.tax.integration.MySqlIntegrationIT.xml'
        }
    $reportCount = @($xmlFiles).Count
    foreach ($file in $xmlFiles) {
        try {
            [xml]$doc = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
            $suite = $doc.testsuite
            $totalTests += [int]$suite.tests
            $totalBad += [int]$suite.failures + [int]$suite.errors + [int]$suite.skipped
        } catch {
            Add-Failure "Unable to parse surefire report: $($file.Name)"
        }
    }
}
$hasReports = ($reportCount -gt 0 -and $totalTests -gt 0)
Assert-Check 'surefire.reports' $hasReports "found $reportCount report(s), tests=$totalTests"
Assert-Check 'surefire.zero-failures' ($hasReports -and $totalBad -eq 0) "failures+errors+skipped=$totalBad"

$readme = Read-ProjectText 'README.md'
$testPlan = Read-ProjectText 'docs/测试/test-plan.md'
$securityReport = Read-ProjectText 'docs/测试/security-test-report.md'
$versionBaseline = Read-ProjectText 'docs/设计/version-baseline.md'
$devDoc = Read-ProjectText 'docs/设计/development-document-v1.0.md'
$defectsReport = Read-ProjectText 'docs/测试/defects-regression.md'
$crossBrowser = Read-ProjectText 'docs/测试/cross-browser-mobile-report.md'

$terminalDocs = [ordered]@{
    'README.md' = $readme
    'docs/测试/test-plan.md' = $testPlan
    'docs/测试/security-test-report.md' = $securityReport
    'docs/设计/version-baseline.md' = $versionBaseline
    'docs/设计/development-document-v1.0.md' = $devDoc
    'docs/测试/defects-regression.md' = $defectsReport
    'docs/测试/cross-browser-mobile-report.md' = $crossBrowser
    'docs/测试/mysql-performance-report.md' = (Read-ProjectText 'docs/测试/mysql-performance-report.md')
    'docs/测试/mysql-native-verification.md' = (Read-ProjectText 'docs/测试/mysql-native-verification.md')
}

if ($hasReports) {
    $count = "$totalTests/$totalTests"
    foreach ($entry in $terminalDocs.GetEnumerator()) {
        Assert-Check ("java-count " + $entry.Key) ($entry.Value.Contains($count)) "expected '$count'"
    }
    Assert-Check 'test-plan.surefire-line' ($testPlan -match ("Tests run: " + $totalTests + ", Failures: 0, Errors: 0, Skipped: 0")) "expected Tests run: $totalTests"
}

Assert-Check 'e2e.test-plan-12-12' ($testPlan.Contains('12/12')) 'expected 12/12'
Assert-Check 'e2e.readme-12-12' ($readme.Contains('12/12')) 'expected 12/12'
Assert-Check 'e2e.cross-browser-12-12' ($crossBrowser.Contains('12/12')) 'expected 12/12'

$seedStrings = @(
    'TD20261003-000012',
    'DECLARATION_SUBMIT',
    'DECLARATION_RETURN',
    'DECLARATION_APPROVE',
    '修改后重新提交申报 TD20261003-000012',
    '已补充劳务报酬说明，复核通过'
)
foreach ($seed in @('db/seed-demo.sql', 'src/test/resources/seed-h2.sql')) {
    $seedText = Read-ProjectText $seed
    $missing = @($seedStrings | Where-Object { -not $seedText.Contains($_) })
    Assert-Check ("seed-chain " + $seed) ($missing.Count -eq 0) ($(if ($missing.Count -eq 0) { 'full review chain present' } else { 'missing: ' + ($missing -join ', ') }))
}

$linkPairs = @(
    @{ Text = '(DEPLOY.md)'; File = 'DEPLOY.md' },
    @{ Text = '(docs/设计/adr.md)'; File = 'docs/设计/adr.md' },
    @{ Text = '(docs/设计/api-route-list.md)'; File = 'docs/设计/api-route-list.md' }
)
foreach ($pair in $linkPairs) {
    $linked = $readme.Contains($pair.Text)
    $exists = Test-Path -LiteralPath (Join-Path $ProjectRoot $pair.File) -PathType Leaf
    Assert-Check ("readme-link " + $pair.File) ($linked -and $exists) "linked=$linked exists=$exists"
}

foreach ($entry in $terminalDocs.GetEnumerator()) {
    Assert-Check ("no-struts-6.1.0 " + $entry.Key) (-not ($entry.Value -match '6\.1\.0')) 'wrong Struts version 6.1.0 must not appear'
}

$perfScript = Join-Path $ProjectRoot 'scripts\run-mysql-performance.ps1'
Assert-Check 'script.run-mysql-performance' (Test-Path -LiteralPath $perfScript -PathType Leaf) 'scripts/run-mysql-performance.ps1 exists'
$layerScript = Join-Path $ProjectRoot 'scripts\verify-layering.ps1'
Assert-Check 'script.verify-layering' (Test-Path -LiteralPath $layerScript -PathType Leaf) 'scripts/verify-layering.ps1 exists'

if ($failures.Count -gt 0) {
    Write-Host ("Docs consistency check FAILED: " + $failures.Count + " failure(s) across " + $checks + " checks.") -ForegroundColor Red
    $failures | ForEach-Object { Write-Host " - $_" -ForegroundColor Red }
    exit 1
}

Write-Host ("Docs consistency check PASSED. Checks: " + $checks + " | Java tests: " + $totalTests + "/" + $totalTests + " | E2E: 12/12") -ForegroundColor Green
