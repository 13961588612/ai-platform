# Phase 0 完成说明

> Phase 0 脚手架已搭建完成，可在本机按以下步骤启动验证。

## 已创建内容

```text
ai-platform/
├── apps/web/                    # Vite + React + CopilotKit（四端模式骨架）
├── services/agent-bff/          # BFF：/api/copilotkit SSE 代理、鉴权上下文
├── services/openharness/        # 独立服务：/v1/health、/v1/agent/run 占位流
│   └── config/skills/           # general-chat、data-query SKILL.md
├── deploy/
│   ├── docker-compose.yml       # APISIX + PG + Redis + OpenHarness
│   ├── apisix/                  # 网关配置 + 路由
│   └── docker/                  # Dockerfiles
└── scripts/
    ├── dev.ps1                  # Windows 一键开发
    ├── sync.ps1                 # uv + pnpm 安装
    └── init-apisix-routes.ps1   # 注册 APISIX 路由
```

## 启动方式

```powershell
# 1. 环境变量（API Key 等写入 .env.local）
copy .env.example .env.local

# 2. 安装依赖
.\scripts\sync.ps1

# 3. 启动（Docker 基础设施 + BFF + 前端）
.\scripts\dev.ps1
```

| 地址 | 说明 |
|------|------|
| http://localhost:9080 | 网关入口（前端 + API） |
| http://localhost:9080/api/health | 健康检查 |
| http://localhost:8000 | BFF（开发时宿主机） |
| http://localhost:8081 | OpenHarness 服务 |

仅启动基础设施：`.\scripts\dev.ps1 -InfraOnly`

### 手动分步启动

```powershell
docker compose -f deploy/docker-compose.yml --profile infra up -d --build
.\scripts\init-apisix-routes.ps1

cd services\agent-bff
uv run python -m agent_bff

cd apps\web
pnpm dev
```

## Phase 0 能力

- 全链路拓扑：前端 → APISIX → BFF → OpenHarness
- `X-USER-ID` + `X-APP-CODE` 透传（dev 下 mock）
- Skills 文件模板（含问数 MCP 清单说明）
- CopilotKit 聊天 UI（当前为**占位 SSE 回复**，尚未接真实 LLM）

## 下一步（Phase 1）

1. 在 `.env.local` 配置 `OPENAI_API_KEY`
2. 接入 OpenAI 兼容 API 与完整 CopilotKit AG-UI 协议
3. 在 `services/openharness/config/mcp/` 挂载数仓 MCP
