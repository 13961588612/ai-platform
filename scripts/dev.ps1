param(
    [switch]$InfraOnly,
    [switch]$NoRoutes
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$ComposeFile = "$Root\deploy\docker-compose.yml"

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
