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
