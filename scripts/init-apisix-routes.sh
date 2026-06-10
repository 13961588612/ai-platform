#!/usr/bin/env bash
# =============================================================================
# 向 APISIX Admin API 批量注册/更新网关路由（Linux / macOS）
#
# 用法:
#   ./scripts/init-apisix-routes.sh
#
# 环境变量（可选）:
#   ADMIN_URL    APISIX Admin API 地址，默认 http://127.0.0.1:9180
#   ADMIN_KEY    Admin API 密钥，须与 deploy/apisix/config.yaml 中 admin_key 一致
#                本地开发默认: local-dev-admin-key
#   ROUTES_FILE  路由 JSON 文件，默认 deploy/apisix/routes.json
#
# 路由文件格式:
#   { "routes": [ { "id": "...", "uri": "...", "upstream": {...}, ... } ] }
#
# 前置条件: APISIX 已启动、Admin 端口 9180 可访问、已安装 jq 与 curl
# 等价 Windows 脚本: scripts/init-apisix-routes.ps1
# Makefile 入口: make routes / make infra
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ADMIN_URL="${ADMIN_URL:-http://127.0.0.1:9180}"
ADMIN_KEY="${ADMIN_KEY:-local-dev-admin-key}"
ROUTES_FILE="${ROUTES_FILE:-$ROOT/deploy/apisix/routes.json}"

if [[ ! -f "$ROUTES_FILE" ]]; then
  echo "Routes file not found: $ROUTES_FILE" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required. Install with: apt install jq / brew install jq" >&2
  exit 1
fi

route_count="$(jq '.routes | length' "$ROUTES_FILE")"
for ((i = 0; i < route_count; i++)); do
  route="$(jq -c ".routes[$i]" "$ROUTES_FILE")"
  id="$(echo "$route" | jq -r '.id')"
  uri="$ADMIN_URL/apisix/admin/routes/$id"
  echo "Upsert route: $id"
  curl -sf -X PUT "$uri" \
    -H "X-API-KEY: $ADMIN_KEY" \
    -H "Content-Type: application/json" \
    -d "$route" >/dev/null
done

echo "APISIX routes initialized."
