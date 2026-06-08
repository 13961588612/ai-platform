# 开发与部署环境规范

## 1. 设计目标

1. **Python 统一用 uv 管理**（agent-bff；openharness-service 镜像构建同样使用 uv）
2. **本地开发全链路经 APISIX**（无旁路网关模式，与生产拓扑一致）
3. **一键切换 dev / staging / prod**：`APP_ENV` + compose 文件
4. **Windows 为主力开发环境**：`scripts/dev.ps1` 为一等公民
5. **密钥不出现在代码库**：`.env.local` + compose secrets

## 2. 环境维度模型

```text
APP_ENV = dev | staging | prod

维度：
  ├── 配置来源    (.env.{APP_ENV} + .env.local 覆盖)
  ├── 网络拓扑    始终：Frontend → APISIX → BFF → OpenHarness
  ├── 鉴权        dev: mock 可选 / staging+: 企微或 ERP JWT
  ├── 日志级别    DEBUG / INFO / WARN
  └── 依赖服务    docker compose profiles
```

## 3. uv Python 环境规范

### 3.1 服务划分

| 服务 | 目录 | 说明 |
|------|------|------|
| agent-bff | `services/agent-bff/` | CopilotKit 协议、会话 |
| openharness-service | `services/openharness/` | 独立 OpenHarness 进程包装与配置 |

```text
services/agent-bff/
├── pyproject.toml
├── uv.lock
├── .python-version
└── src/agent_bff/

services/openharness/
├── pyproject.toml          # 依赖 openharness-ai
├── uv.lock
├── Dockerfile
├── config/                 # Skills、MCP 配置
└── src/openharness_service/
```

### 3.2 常用命令（Windows PowerShell）

```powershell
# 一次性安装 uv
irm https://astral.sh/uv/install.ps1 | iex

# BFF
cd services/agent-bff
uv sync
uv run python -m agent_bff

# OpenHarness 服务（本地调试，生产用 compose）
cd services/openharness
uv sync
uv run python -m openharness_service
```

### 3.3 BFF 与 OpenHarness 的关系（已确认）

- **OpenHarness 为独立服务**，BFF 通过 `OPENHARNESS_URL`（如 `http://openharness:8080`）HTTP 调用
- BFF **不**将 `openharness-ai` 作为 library 嵌入（仅 OpenHarness 服务容器内依赖）

## 4. 配置分层

### 4.1 文件优先级

```text
.env → .env.{APP_ENV} → .env.local → 环境变量 / compose secrets
```

### 4.2 关键环境变量

| 变量 | dev 示例 | prod 示例 | 说明 |
|------|----------|-----------|------|
| `APP_ENV` | `dev` | `prod` | 模式开关 |
| `VITE_GATEWAY_URL` | `http://localhost:9080` | `https://ai.company.com` | 前端统一网关地址 |
| `VITE_APP_MODE` | `wework-app` 等 | 同左 | = `X-APP-CODE` |
| `BFF_PORT` | `8000` | `8000` | |
| `OPENHARNESS_URL` | `http://localhost:8081` | `http://openharness:8081` | BFF → OpenHarness |
| `DATABASE_URL` | `postgresql://ai:ai@localhost:5432/ai_platform` | compose 内网 | |
| `REDIS_URL` | `redis://localhost:6379/0` | compose 内网 | |
| `DW_API_BASE_URL` | 数仓 API 基址 | 内网地址 | 仅 OpenHarness |
| `OPENAI_API_BASE` | `https://api.openai.com/v1` | 兼容端点 | 仅 OpenHarness |
| `AUTH_MODE` | `mock` | `wework` / `erp_jwt` | |
| `LOG_LEVEL` | `DEBUG` | `INFO` | |

> LLM API Key 仅配置在 `openharness-service` 环境变量中。

### 4.3 前端（Vite）

| 变量 | 说明 |
|------|------|
| `VITE_GATEWAY_URL` | CopilotKit `runtimeUrl` 基址（= APISIX 地址） |
| `VITE_APP_MODE` | `standalone-web` \| `wework-app` \| `wework-bot` \| `erp-embed-web` |
| `VITE_APP_ENV` | 界面环境角标 |

## 5. 运行模式

### 5.1 `dev` 本地开发（Windows）

```text
┌──────────┐     ┌──────────┐     ┌──────────┐     ┌──────────────────┐
│ Vite     │────▶│  APISIX  │────▶│   BFF    │────▶│ openharness-svc  │
│  :5173   │     │  :9080   │     │  :8000   │     │  :8081           │
└──────────┘     └──────────┘     └──────────┘     └──────────────────┘
     ↑ 热重载          ↑ docker compose              ↑ uv run --reload
```

**启动顺序（规划 `scripts/dev.ps1`）**

1. `docker compose --profile infra up -d`（APISIX、PG、Redis、OpenHarness）
2. `uv run` 启动 BFF（宿主机，便于断点调试）
3. `pnpm dev` 启动 Vite（宿主机）
4. APISIX 将 `/api` 反代 BFF，将 `/` 反代 `host.docker.internal:5173`

**约束**：禁止 `BYPASS_GATEWAY`；所有请求必须经 `:9080`。

### 5.2 `staging` 类生产

- 全容器化 `docker compose --profile full up`
- 真实企微 OAuth 测试应用
- 镜像 tag 与 prod 一致

### 5.3 `prod`（Docker Compose）

```text
用户 → APISIX:9080 → web(nginx) / bff / openharness
                          ↓
                    postgres, redis, minio
```

- 无热重载、无 mock 鉴权
- `docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d`
- 建议 BFF 2 worker、OpenHarness 可按 CPU 调整副本

## 6. Docker Compose 服务清单（规划）

| 服务 | Profile | 端口 |
|------|---------|------|
| apisix + etcd | `infra`, `full` | 9080, 9000 |
| postgres | `infra`, `full` | 5432 |
| redis | `infra`, `full` | 6379 |
| openharness | `infra`, `full` | 8081 |
| agent-bff | `full` | 8000 |
| web (nginx) | `full` | 80 |

```powershell
# 开发：仅基础设施 + OpenHarness
docker compose --profile infra up -d

# 生产全栈
docker compose --profile full -f deploy/docker-compose.prod.yml up -d
```

## 7. 统一入口（规划）

```powershell
# scripts/dev.ps1
.\scripts\dev.ps1          # infra + bff + frontend
.\scripts\dev.ps1 -InfraOnly
.\scripts\dev.ps1 -BffOnly
```

```makefile
# Makefile（可选，供 CI/Linux 使用）
dev: infra-up bff fe
infra-up:
deploy-prod:
```

## 8. 模式切换检查表

| 检查项 | dev | staging | prod |
|--------|-----|---------|------|
| 流量经 APISIX | ✅ 必须 | ✅ | ✅ |
| `AUTH_MODE=mock` | 可选 | ❌ | ❌ |
| APISIX 默认密码 | 可容忍 | 必须修改 | 必须修改 |
| HTTPS | 可选 | ✅ | ✅ |
| `uv.lock` / `pnpm-lock.yaml` 一致 | ✅ | ✅ | ✅ |

## 9. Windows 开发注意

| 项 | 说明 |
|----|------|
| uv 安装 | `irm https://astral.sh/uv/install.ps1 \| iex` |
| Docker Desktop | WSL2 后端，运行 APISIX/etcd/数据层 |
| 宿主机反代 | APISIX upstream 使用 `host.docker.internal` 指向 Vite/BFF |
| 脚本 | 主入口 `dev.ps1`；避免 bash-only 语法 |
| 行尾 | `.gitattributes` 建议 `* text=auto` |

## 10. 模式切换总结

| 意图 | APP_ENV | 命令 |
|------|---------|------|
| 日常开发 | `dev` | `.\scripts\dev.ps1` |
| 上线前验证 | `staging` | `docker compose --profile full up` |
| 生产 | `prod` | `docker compose -f ...prod.yml up -d` |

**核心原则**：切换模式只改 `APP_ENV` 与 env 文件；**开发与生产网络拓扑一致（均经 APISIX）**。
