<#
.SYNOPSIS
    同步项目全部本地开发依赖（Windows）

.DESCRIPTION
    依次安装/更新以下模块的依赖：
      - services/agent-bff   → uv sync（Python BFF 层）
      - services/openharness   → uv sync（Agent 执行层）
      - apps/web               → pnpm install（CopilotKit 前端）

    首次克隆仓库或 pyproject.toml / package.json 变更后执行。

.EXAMPLE
    .\scripts\sync.ps1

.NOTES
    前置依赖：uv（Python 包管理）、Node.js 20+
    pnpm 未安装时会自动通过 corepack 激活 pnpm@9.15.0
    等价 Linux 脚本：scripts/sync.sh
    Makefile 入口：make sync
#>
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot

Write-Host "==> uv sync: agent-bff"
Push-Location "$Root\services\agent-bff"
uv sync
Pop-Location

Write-Host "==> uv sync: openharness"
Push-Location "$Root\services\openharness"
uv sync
Pop-Location

Write-Host "==> pnpm install: web"
Push-Location "$Root\apps\web"
if (-not (Get-Command pnpm -ErrorAction SilentlyContinue)) {
    corepack enable
    corepack prepare pnpm@9.15.0 --activate
}
pnpm install
Pop-Location

Write-Host "Dependencies synced."
