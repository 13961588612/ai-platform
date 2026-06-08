# 企业统一 AI Agent 平台

> CopilotKit + Apache APISIX + OpenHarness · Phase 0 脚手架已就绪

## 快速开始（Windows）

### 1. 前置依赖

- [Docker Desktop](https://www.docker.com/products/docker-desktop/)
- [uv](https://docs.astral.sh/uv/)：`irm https://astral.sh/uv/install.ps1 | iex`
- Node.js 22+（含 corepack / pnpm）

### 2. 初始化

```powershell
# 复制环境变量（按需填入 OPENAI_API_KEY 等于 .env.local）
copy .env.example .env.local

# 安装依赖
.\scripts\sync.ps1
```

### 3. 启动开发环境

```powershell
.\scripts\dev.ps1
```

将启动：

| 组件 | 地址 |
|------|------|
| 网关 APISIX | http://localhost:9080 |
| 前端（经网关） | http://localhost:9080 |
| Vite 直连 | http://localhost:5173 |
| agent-bff | http://localhost:8000 |
| openharness-service | http://localhost:8081 |
| 健康检查 | http://localhost:9080/api/health |

仅启动基础设施：`.\scripts\dev.ps1 -InfraOnly`

### 4. 手动启动（分终端）

```powershell
docker compose -f deploy/docker-compose.yml --profile infra up -d --build
.\scripts\init-apisix-routes.ps1

cd services\agent-bff
uv run python -m agent_bff

cd apps\web
pnpm dev
```

## 项目结构

```text
apps/web/                 # Vite + React + CopilotKit
services/agent-bff/       # 协议适配 BFF（uv）
services/openharness/     # OpenHarness 独立服务（uv）
deploy/                   # Docker Compose + APISIX
scripts/dev.ps1           # Windows 开发入口
docs/                     # 设计文档
```

## 已确认技术决策

| 维度 | 决策 |
|------|------|
| 并发 | 100–200 |
| MVP | 通用问答、Skills、问数（数仓 MCP）、A2UI |
| 入口 | `standalone-web` / `wework-app` / `wework-bot` / `erp-embed-web` |
| LLM | OpenAI 兼容 API |
| 部署 | Docker Compose |

## 文档

- [Phase 0 完成说明](docs/phase-0-finish.md)
- [架构设计](docs/01-architecture.md)
- [MVP 范围](docs/07-mvp-scope.md)
- [嵌入方案](docs/08-embedding.md)
- [API 契约](docs/04-api-contract.md)

## 当前阶段

**Phase 0 完成**：基础设施 + 健康检查 + SSE 占位联通。

**Phase 1 下一步**：接入真实 OpenAI 兼容 API 与 CopilotKit AG-UI 完整协议；挂载数仓 MCP。
