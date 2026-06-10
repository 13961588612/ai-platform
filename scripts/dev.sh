#!/usr/bin/env bash
# =============================================================================
# Phase 0 本地开发一键启动脚本（Linux / macOS）
#
# 用法:
#   ./scripts/dev.sh                 # 完整启动：基础设施 + 路由 + BFF + Web
#   ./scripts/dev.sh --infra-only    # 仅启动 Docker 基础设施
#   ./scripts/dev.sh --no-routes     # 跳过 APISIX 路由初始化
#   ./scripts/dev.sh --help
#
# 启动顺序:
#   1. docker compose --profile infra（APISIX / etcd / PG / Redis / OpenHarness）
#   2. 等待 APISIX Admin 就绪 → 调用 init-apisix-routes.sh 注册路由
#   3. 后台启动 agent-bff 与 web，日志写入 .logs/
#
# 典型访问地址:
#   Gateway:  http://localhost:9080
#   BFF:      http://localhost:8000
#   Harness:  http://localhost:8081
#   Vite:     http://localhost:5173
#   Health:   http://localhost:9080/api/health
#
# 前置依赖: Docker、uv、pnpm、curl
# 等价 Windows 脚本: scripts/dev.ps1
# Makefile 入口: make dev
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
COMPOSE_FILE="$ROOT/deploy/docker-compose.yml"

INFRA_ONLY=0
NO_ROUTES=0

usage() {
  cat <<'EOF'
用法: dev.sh [选项]

选项:
  --infra-only   仅启动基础设施（docker compose --profile infra）
  --no-routes    跳过 APISIX 路由初始化
  -h, --help     显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --infra-only) INFRA_ONLY=1 ;;
    --no-routes) NO_ROUTES=1 ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

# 轮询 HTTP 端点，等待 APISIX Admin API 可用（默认最多 60 秒）
wait_http_ok() {
  local url="$1"
  local retries="${2:-30}"
  for ((i = 0; i < retries; i++)); do
    if curl -sf --max-time 3 "$url" >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
  done
  return 1
}

# 后台启动进程，stdout/stderr 重定向到 .logs/<name>.log，PID 写入 .logs/<name>.pid
start_background() {
  local name="$1"
  local workdir="$2"
  shift 2
  local logfile="$ROOT/.logs/${name}.log"
  mkdir -p "$ROOT/.logs"
  echo "==> Starting $name (log: $logfile)"
  (
    cd "$workdir"
    exec "$@"
  ) >>"$logfile" 2>&1 &
  echo "$!" >"$ROOT/.logs/${name}.pid"
}

echo "==> Starting infrastructure (docker compose --profile infra)"
docker compose -f "$COMPOSE_FILE" --profile infra up -d --build

if [[ "$NO_ROUTES" -eq 0 ]]; then
  echo "==> Waiting for APISIX admin..."
  if wait_http_ok "http://127.0.0.1:9180/apisix/admin/routes"; then
    bash "$SCRIPT_DIR/init-apisix-routes.sh"
  else
    echo "WARNING: APISIX admin not ready; run scripts/init-apisix-routes.sh manually." >&2
  fi
fi

if [[ "$INFRA_ONLY" -eq 1 ]]; then
  echo "Infrastructure ready. BFF: uv run python -m agent_bff | Web: pnpm dev"
  exit 0
fi

start_background "agent-bff" "$ROOT/services/agent-bff" uv run python -m agent_bff
start_background "web" "$ROOT/apps/web" pnpm dev

cat <<EOF

Phase 0 dev stack starting:
  Gateway:  http://localhost:9080
  BFF:      http://localhost:8000
  Harness:  http://localhost:8081
  Vite:     http://localhost:5173 (also via gateway)

Health:   http://localhost:9080/api/health

Logs:
  $ROOT/.logs/agent-bff.log
  $ROOT/.logs/web.log

Stop background services:
  kill \$(cat $ROOT/.logs/agent-bff.pid) \$(cat $ROOT/.logs/web.pid) 2>/dev/null || true

EOF
