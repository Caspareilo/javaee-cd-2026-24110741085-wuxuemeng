param(
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

function Read-EnvValue {
    param(
        [string]$Name,
        [string]$DefaultValue
    )

    $processValue = [Environment]::GetEnvironmentVariable($Name)
    if (-not [string]::IsNullOrWhiteSpace($processValue)) {
        return $processValue
    }

    $envFile = Join-Path $projectRoot '.env'
    if (Test-Path -LiteralPath $envFile) {
        foreach ($line in Get-Content -LiteralPath $envFile -Encoding UTF8) {
            $trimmed = $line.Trim()
            if ($trimmed -eq '' -or $trimmed.StartsWith('#')) {
                continue
            }
            $parts = $trimmed.Split('=', 2)
            if ($parts.Count -eq 2 -and $parts[0].Trim() -eq $Name) {
                return $parts[1].Trim()
            }
        }
    }
    return $DefaultValue
}

function New-RandomPassword {
    param([int]$Length = 32)

    $chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
    $bytes = [byte[]]::new($Length)
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $rng.GetBytes($bytes)
    } finally {
        $rng.Dispose()
    }
    $builder = New-Object System.Text.StringBuilder
    foreach ($b in $bytes) {
        [void]$builder.Append($chars[$b % $chars.Length])
    }
    return $builder.ToString()
}

function Ensure-LocalEnv {
    $envFile = Join-Path $projectRoot '.env'
    $templateFile = Join-Path $projectRoot '.env.docker.example'
    if (Test-Path -LiteralPath $envFile) {
        $lines = @(Get-Content -LiteralPath $envFile -Encoding UTF8)
    } elseif (Test-Path -LiteralPath $templateFile) {
        $lines = @(Get-Content -LiteralPath $templateFile -Encoding UTF8)
    } else {
        $lines = @('APP_PORT=18082', 'MYSQL_DATABASE=tax_demo', 'MYSQL_USER=tax_app', 'MYSQL_PASSWORD=', 'MYSQL_ROOT_PASSWORD=')
    }

    $inherited = @{}
    $inspectLines = docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' tax-jee-mysql 2>$null
    if ($LASTEXITCODE -eq 0 -and $inspectLines) {
        foreach ($entry in @($inspectLines)) {
            if ($entry -match '^(MYSQL_PASSWORD|MYSQL_ROOT_PASSWORD)=(.*)$' -and -not [string]::IsNullOrWhiteSpace($matches[2])) {
                $inherited[$matches[1]] = $matches[2].Trim()
            }
        }
    }

    $secrets = @('MYSQL_PASSWORD', 'MYSQL_ROOT_PASSWORD')
    $changed = $false
    $reusedExisting = $false
    $result = New-Object System.Collections.Generic.List[string]
    $seen = @{}
    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        $matched = $false
        if ($trimmed -ne '' -and -not $trimmed.StartsWith('#')) {
            $parts = $trimmed.Split('=', 2)
            if ($parts.Count -eq 2 -and ($secrets -contains $parts[0].Trim())) {
                $name = $parts[0].Trim()
                $value = $parts[1].Trim()
                if ([string]::IsNullOrWhiteSpace($value)) {
                    if ($inherited.ContainsKey($name) -and -not [string]::IsNullOrWhiteSpace($inherited[$name])) {
                        $value = $inherited[$name]
                        $reusedExisting = $true
                    } else {
                        $value = New-RandomPassword
                    }
                    $changed = $true
                }
                $result.Add("$name=$value")
                $seen[$name] = $true
                $matched = $true
            }
        }
        if (-not $matched) {
            $result.Add($line)
        }
    }
    foreach ($name in $secrets) {
        if (-not $seen.ContainsKey($name)) {
            $value = ''
            if ($inherited.ContainsKey($name) -and -not [string]::IsNullOrWhiteSpace($inherited[$name])) {
                $value = $inherited[$name]
                $reusedExisting = $true
            } else {
                $value = New-RandomPassword
            }
            $result.Add("$name=$value")
            $changed = $true
        }
    }

    if ($changed -or -not (Test-Path -LiteralPath $envFile)) {
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [IO.File]::WriteAllLines($envFile, $result.ToArray(), $utf8NoBom)
        if ($reusedExisting) {
            Write-Host '已生成本地 .env：沿用现有数据库容器的数据库密码（不显示明文，也不提交到 Git）。' -ForegroundColor Yellow
        } else {
            Write-Host '已生成本地 .env：模板中空白的数据库密码已填入随机强密码（不显示明文，也不提交到 Git）。' -ForegroundColor Yellow
        }
    }
}

function Ensure-DatabaseSchema {
    $mysqlUser = Read-EnvValue -Name 'MYSQL_USER' -DefaultValue 'tax_app'
    $mysqlPassword = Read-EnvValue -Name 'MYSQL_PASSWORD' -DefaultValue ''
    $mysqlDatabase = Read-EnvValue -Name 'MYSQL_DATABASE' -DefaultValue 'tax_demo'
    $sql = "SELECT column_name FROM information_schema.columns WHERE table_schema='$mysqlDatabase' AND table_name='sys_user' AND column_name IN ('failed_login_count','locked_until');"
    $columns = $null
    for ($attempt = 0; $attempt -lt 45; $attempt++) {
        $output = docker compose exec -T -e "MYSQL_PWD=$mysqlPassword" mysql mysql -h 127.0.0.1 -u $mysqlUser -D $mysqlDatabase -N -B -e $sql 2>$null
        if ($LASTEXITCODE -eq 0) {
            $columns = @($output | ForEach-Object { $_.ToString().Trim() } | Where-Object { $_ -ne '' })
            break
        }
        Start-Sleep -Seconds 2
    }
    if ($null -eq $columns) {
        Write-Host '无法连接 MySQL 校验表结构，请查看 docker compose logs mysql。' -ForegroundColor Red
        exit 1
    }
    foreach ($column in @('failed_login_count', 'locked_until')) {
        if ($columns -notcontains $column) {
            if ($column -eq 'failed_login_count') {
                $alter = 'ALTER TABLE sys_user ADD COLUMN failed_login_count INT NOT NULL DEFAULT 0'
            } else {
                $alter = 'ALTER TABLE sys_user ADD COLUMN locked_until DATETIME NULL'
            }
            Write-Host "检测到旧数据库缺少列 $column，正在补齐表结构..."
            docker compose exec -T -e "MYSQL_PWD=$mysqlPassword" mysql mysql -h 127.0.0.1 -u $mysqlUser -D $mysqlDatabase -e $alter
            if ($LASTEXITCODE -ne 0) {
                Write-Host "补列 $column 失败，请备份并人工检查数据库结构。" -ForegroundColor Red
                exit 1
            }
        }
    }

    $reviewMigrationPath = Join-Path $projectRoot `
        'db\migrations\20261230-add-declaration-review-reject-count.sql'
    if (-not (Test-Path -LiteralPath $reviewMigrationPath -PathType Leaf)) {
        Write-Host '缺少审核退回次数数据库迁移脚本。' -ForegroundColor Red
        exit 1
    }
    Write-Host '正在校验并回填 declaration_review.reject_count...'
    $reviewMigrationSql = Get-Content -LiteralPath $reviewMigrationPath -Raw
    $reviewMigrationSql | docker compose exec -T `
        -e "MYSQL_PWD=$mysqlPassword" mysql mysql -h 127.0.0.1 -u $mysqlUser `
        -D $mysqlDatabase
    if ($LASTEXITCODE -ne 0) {
        Write-Host '补列 reject_count 或回填历史退回次数失败，请备份并人工检查数据库结构。' -ForegroundColor Red
        exit 1
    }

    $indexSql = "SELECT COUNT(*) FROM information_schema.statistics WHERE table_schema='$mysqlDatabase' AND table_name='tax_declaration' AND index_name='idx_declaration_pending_review';"
    $indexCount = docker compose exec -T -e "MYSQL_PWD=$mysqlPassword" mysql mysql -h 127.0.0.1 -u $mysqlUser -D $mysqlDatabase -N -B -e $indexSql 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($indexCount)) {
        Write-Host '无法校验 tax_declaration 索引状态。' -ForegroundColor Red
        exit 1
    }
    if ((($indexCount | Out-String).Trim()) -eq '0') {
        Write-Host '检测到旧数据库缺少索引 idx_declaration_pending_review，正在补齐...'
        docker compose exec -T -e "MYSQL_PWD=$mysqlPassword" mysql mysql -h 127.0.0.1 -u $mysqlUser -D $mysqlDatabase -e 'ALTER TABLE tax_declaration ADD KEY idx_declaration_pending_review (deleted, status, submitted_at, id)'
        if ($LASTEXITCODE -ne 0) {
            Write-Host '补索引 idx_declaration_pending_review 失败，请备份并人工检查数据库结构。' -ForegroundColor Red
            exit 1
        }
    }
}

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host '未找到 docker 命令。请先安装并启动 Docker Desktop。' -ForegroundColor Red
    exit 1
}

docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Docker Engine 尚未运行。请打开 Docker Desktop，等待显示 Engine running。' -ForegroundColor Red
    exit 1
}

docker compose version *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host '当前 Docker 不包含 Compose V2，请安装最新版 Docker Desktop。' -ForegroundColor Red
    exit 1
}

Ensure-LocalEnv

foreach ($requiredSecret in @('MYSQL_PASSWORD', 'MYSQL_ROOT_PASSWORD')) {
    $value = Read-EnvValue -Name $requiredSecret -DefaultValue ''
    if ([string]::IsNullOrWhiteSpace($value)) {
        Write-Host "缺少必填配置 $requiredSecret。" -ForegroundColor Red
        Write-Host "无法写入本地 .env。请检查 '$projectRoot' 的写权限，或手动复制 .env.docker.example 为 .env 后填写两项数据库密码。" -ForegroundColor Yellow
        exit 1
    }
}

$appPort = Read-EnvValue -Name 'APP_PORT' -DefaultValue '18082'
$appUrl = "http://localhost:$appPort"
$loginUrl = "$appUrl/auth/login.action"

Write-Host '正在构建传统 Java EE 镜像并启动 Struts + JSP + MySQL...'
Write-Host '首次运行需要下载 Maven、Tomcat 与 MySQL 镜像，请耐心等待。'
docker compose up -d --build
if ($LASTEXITCODE -ne 0) {
    Write-Host 'docker compose up 执行失败。' -ForegroundColor Red
    docker compose ps
    exit 1
}

Ensure-DatabaseSchema

Write-Host '容器已创建，正在等待 Struts 登录页响应...'
$healthy = $false
for ($attempt = 0; $attempt -lt 120; $attempt++) {
    try {
        $response = Invoke-WebRequest -Uri $loginUrl -UseBasicParsing -TimeoutSec 3
        if ($response.StatusCode -eq 200 -and $response.Content -match '税务业务管理平台') {
            $healthy = $true
            break
        }
    } catch {
        # Tomcat, Struts and MySQL may still be initialising.
    }
    Start-Sleep -Seconds 2
}

if (-not $healthy) {
    Write-Host '系统未在预期时间内就绪。请查看容器状态与日志：' -ForegroundColor Red
    docker compose ps
    docker compose logs --tail=160 app
    docker compose logs --tail=80 mysql
    exit 1
}

docker compose ps
Write-Host ''
Write-Host "系统已启动：$appUrl" -ForegroundColor Green
Write-Host '演示账号（密码区分大小写）：'
Write-Host '  admin / Admin@123        系统管理员'
Write-Host '  clerk1 / Clerk@123       申报经办员'
Write-Host '  reviewer1 / Reviewer@123 申报审核员'
Write-Host '  analyst1 / Analyst@123   统计分析员'
Write-Host '  viewer1 / Viewer@123     只读访客'
Write-Host ''
Write-Host '技术栈：Struts 6.13.0 + JSP/JSTL + JDBC + MySQL 8 + Tomcat 9（全程 javax.servlet）'
Write-Host '登录页支持自助注册；新账号默认分配只读访客（VIEWER）角色。'

if (-not $NoBrowser) {
    Start-Process $appUrl
}
