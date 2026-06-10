<#
.SYNOPSIS
    向 APISIX Admin API 批量注册/更新网关路由（Windows）

.DESCRIPTION
    读取 deploy/apisix/routes.json，逐条 PUT 到 APISIX Admin API。
    路由定义包括：/api/copilotkit、/api/health、静态资源代理等。

    路由文件格式:
      { "routes": [ { "id": "...", "uri": "...", "upstream": {...}, ... } ] }

.PARAMETER AdminUrl
    APISIX Admin API 地址，默认 http://127.0.0.1:9180

.PARAMETER AdminKey
    Admin API 密钥，须与 deploy/apisix/config.yaml 中 admin_key 一致。
    本地开发默认: local-dev-admin-key

.PARAMETER RoutesFile
    路由 JSON 文件路径，默认 deploy/apisix/routes.json

.EXAMPLE
    .\scripts\init-apisix-routes.ps1

.EXAMPLE
    .\scripts\init-apisix-routes.ps1 -AdminKey "your-prod-key"

.NOTES
    前置条件: APISIX 容器已启动且 Admin 端口 9180 可访问
    等价 Linux 脚本: scripts/init-apisix-routes.sh
    Makefile 入口: make routes / make infra
#>
param(
    [string]$AdminUrl = "http://127.0.0.1:9180",
    [string]$AdminKey = "local-dev-admin-key",
    [string]$RoutesFile = "$PSScriptRoot\..\deploy\apisix\routes.json"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $RoutesFile)) {
    throw "Routes file not found: $RoutesFile"
}

$payload = Get-Content $RoutesFile -Raw | ConvertFrom-Json

foreach ($route in $payload.routes) {
    $id = $route.id
    $uri = "$AdminUrl/apisix/admin/routes/$id"
    $body = $route | ConvertTo-Json -Depth 20
    Write-Host "Upsert route: $id"
    Invoke-RestMethod -Method Put -Uri $uri -Headers @{ "X-API-KEY" = $AdminKey } -Body $body -ContentType "application/json"
}

Write-Host "APISIX routes initialized."
