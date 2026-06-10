<#
.SYNOPSIS
    Phase 0 本地开发一键启动脚本（Windows）

.DESCRIPTION
    按顺序完成以下步骤：
      1. 启动基础设施（docker compose --profile infra）：APISIX、etcd、PostgreSQL、Redis、OpenHarness
      2. 等待 APISIX Admin API 就绪后，自动注册网关路由（init-apisix-routes.ps1）
      3. 在新 PowerShell 窗口中启动 agent-bff 与 web 前端

    典型访问地址：
      Gateway:  http://localhost:9080
      BFF:      http://localhost:8000
      Harness:  http://localhost:8081
      Vite:     http://localhost:5173
      Health:   http://localhost:9080/api/health

.PARAMETER InfraOnly
    仅启动 Docker 基础设施，不启动 BFF 与 Web。
    适合只想跑网关 + 数据库，手动在 IDE 里调试后端/前端时使用。

.PARAMETER NoRoutes
    跳过 APISIX 路由初始化。
    适合路由已注册、或 APISIX 尚未完全启动时避免重复写入。

.EXAMPLE
    .\scripts\dev.ps1
    # 完整启动：基础设施 + 路由 + BFF + Web

.EXAMPLE
    .\scripts\dev.ps1 -InfraOnly
    # 仅启动 Docker 基础设施

.EXAMPLE
    .\scripts\dev.ps1 -NoRoutes
    # 启动全部服务，但不写入 APISIX 路由

.NOTES
    前置依赖：Docker Desktop、uv、pnpm（pnpm 缺失时 sync.ps1 会自动通过 corepack 安装）
    等价 Linux 脚本：scripts/dev.sh
    Makefile 入口：make dev
#>
param(
    [switch]$InfraOnly,
    [switch]$NoRoutes
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$ComposeFile = "$Root\deploy\docker-compose.yml"

# 轮询 HTTP 端点，等待 APISIX Admin API 可用（默认最多 60 秒）
function Wait-HttpOk {
    param([string]$Url, [int]$Retries = 30)
    for ($i = 0; $i -lt $Retries; $i++) {
        try {
            Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 3 | Out-Null
            return $true
        } catch {
            Start-Sleep -Seconds 2
        }
    }
    return $false
}

Write-Host "==> Starting infrastructure (docker compose --profile infra)"
docker compose -f $ComposeFile --profile infra up -d --build

if (-not $NoRoutes) {
    Write-Host "==> Waiting for APISIX admin..."
    if (Wait-HttpOk "http://127.0.0.1:9180/apisix/admin/routes") {
        & "$PSScriptRoot\init-apisix-routes.ps1"
    } else {
        Write-Warning "APISIX admin not ready; run scripts\init-apisix-routes.ps1 manually."
    }
}

if ($InfraOnly) {
    Write-Host "Infrastructure ready. BFF: uv run python -m agent_bff | Web: pnpm dev"
    exit 0
}

# BFF 与 Web 各开独立窗口，便于查看实时日志
Write-Host "==> Starting agent-bff (new window)"
Start-Process powershell -ArgumentList @(
    "-NoExit", "-Command",
    "cd '$Root\services\agent-bff'; uv run python -m agent_bff"
)

Write-Host "==> Starting web (new window)"
Start-Process powershell -ArgumentList @(
    "-NoExit", "-Command",
    "cd '$Root\apps\web'; pnpm dev"
)

Write-Host @"

Phase 0 dev stack starting:
  Gateway:  http://localhost:9080
  BFF:      http://localhost:8000
  Harness:  http://localhost:8081
  Vite:     http://localhost:5173 (also via gateway)

Health:   http://localhost:9080/api/health

"@
