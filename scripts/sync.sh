#!/usr/bin/env bash
# =============================================================================
# 同步项目全部本地开发依赖（Linux / macOS）
#
# 用法:
#   ./scripts/sync.sh
#
# 依次安装/更新:
#   services/agent-bff   → uv sync（Python BFF 层）
#   services/openharness → uv sync（Agent 执行层）
#   apps/web             → pnpm install（CopilotKit 前端）
#
# 适用场景: 首次克隆仓库、pyproject.toml 或 package.json 变更后
#
# 前置依赖: uv、Node.js 20+
# pnpm 未安装时会自动通过 corepack 激活 pnpm@9.15.0
# 等价 Windows 脚本: scripts/sync.ps1
# Makefile 入口: make sync
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "==> uv sync: agent-bff"
(cd "$ROOT/services/agent-bff" && uv sync)

echo "==> uv sync: openharness"
(cd "$ROOT/services/openharness" && uv sync)

echo "==> pnpm install: web"
cd "$ROOT/apps/web"
if ! command -v pnpm >/dev/null 2>&1; then
  corepack enable
  corepack prepare pnpm@9.15.0 --activate
fi
pnpm install

echo "Dependencies synced."
