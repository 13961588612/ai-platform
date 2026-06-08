# 项目结构规划

> 需求已确认。**Phase 0 脚手架已生成**（占位实现，待 Phase 1 接入真实 LLM/MCP）。

## 1. 顶层布局

```text
ai-platform/
├── README.md
├── .env.example
├── .gitignore
├── Makefile                      # CI/Linux 可选
│
├── docs/
│   ├── 01-architecture.md
│   ├── 02-gaps-and-additions.md
│   ├── 03-dev-deploy-environment.md
│   ├── 04-api-contract.md
│   ├── 05-project-structure.md
│   ├── 06-open-questions.md
│   ├── 07-mvp-scope.md
│   └── 08-embedding.md
│
├── apps/
│   └── web/                      # Vite + React + CopilotKit + pnpm
│       ├── package.json
│       ├── pnpm-lock.yaml
│       ├── vite.config.ts
│       └── src/
│           ├── modes/            # standalone-web / wework-app / wework-bot / erp-embed-web
│           ├── components/       # CopilotKit 包装、A2UI 扩展
│           ├── lib/              # auth、gateway
│           └── main.tsx
│
├── services/
│   ├── agent-bff/                # 协议适配 + 会话（uv）
│   │   ├── pyproject.toml
│   │   ├── uv.lock
│   │   └── src/agent_bff/
│   │       ├── main.py
│   │       ├── routes/           # copilotkit, auth
│   │       ├── adapters/         # openharness HTTP 客户端
│   │       # knowledge/          # 二期：RAG、pgvector
│   │       └── streaming/        # AG-UI SSE
│   │
│   └── openharness/              # OpenHarness 独立服务（uv）
│       ├── pyproject.toml
│       ├── uv.lock
│       ├── Dockerfile
│       ├── config/
│       │   ├── skills/           # Skills 定义
│       │   └── mcp/              # MCP（含数仓 API）
│       └── src/openharness_service/
│           └── main.py           # HTTP API 包装 OpenHarness
│
├── deploy/
│   ├── docker-compose.yml
│   ├── docker-compose.prod.yml
│   ├── apisix/
│   │   ├── config.yaml
│   │   └── routes/
│   └── docker/
│       ├── Dockerfile.bff
│       ├── Dockerfile.web
│       └── Dockerfile.openharness
│
├── scripts/
│   ├── dev.ps1                   # Windows 主开发脚本
│   ├── dev.sh                    # Linux/CI 可选
│   └── sync.ps1                  # uv sync + pnpm install
│
└── .github/workflows/            # CI（平台待定）
```

## 2. 模块边界

```text
┌─────────────────────────────────────────────────────────┐
│ apps/web (Vite+React+pnpm)                              │
│  · 四模式：standalone-web / wework-app / wework-bot / erp-embed-web │
│  · 仅连 APISIX，不持 LLM Key                             │
└───────────────────────────┬─────────────────────────────┘
                            │ HTTPS/SSE
┌───────────────────────────▼─────────────────────────────┐
│ APISIX                                                  │
└───────────────────────────┬─────────────────────────────┘
                            │
┌───────────────────────────▼─────────────────────────────┐
│ services/agent-bff                                      │
│  · AG-UI SSE · 会话 · 鉴权                               │
└───────────────────────────┬─────────────────────────────┘
                            │ HTTP OPENHARNESS_URL
┌───────────────────────────▼─────────────────────────────┐
│ services/openharness（独立容器）                         │
│  · Skills · MCP · 问数 · LLM（公有云 Key）                │
└───────────────────────────┬─────────────────────────────┘
                            │
┌───────────────────────────▼─────────────────────────────┐
│ PostgreSQL · Redis · 数仓 API（外部）                     │
└─────────────────────────────────────────────────────────┘
```

## 3. 脚手架创建顺序

1. `deploy/docker-compose.yml` — infra profile（APISIX、PG、Redis）
2. `services/openharness` — uv 项目 + Dockerfile
3. `services/agent-bff` — uv 项目 + OpenHarness HTTP 客户端
4. `apps/web` — `pnpm create vite` + CopilotKit
5. `scripts/dev.ps1` + `.env.example`
6. POC Phase 0–1：SSE 联通
7. Phase 2–4：A2UI、数仓问数、MCP、嵌入（知识库 Phase 5 二期）

## 4. 刻意不包含（当前阶段）

- 业务实现代码
- K8s 清单
- Admin 后台（二期）
