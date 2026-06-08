# 架构设计

## 1. 文档目的

明确前端、网关、Agent 后端三层架构的选型、职责边界、数据流、部署规范与生产标准，作为开发、部署、运维的唯一技术依据。

## 2. 适用范围

- 企业内部统一 AI 对话（**100–200 并发**）
- 首期能力：通用问答、Skills、问数（数仓 API）、MCP；知识库二期
- 富交互 Agent（A2UI，MVP 必选）
- 多端交付：独立 Web 站点、企微 APP H5、公司 ERP iframe 嵌入

## 3. 核心选型

| 组件 | 版本策略 | 许可证 | 说明 |
|------|----------|--------|------|
| CopilotKit | 锁定 minor | MIT | 唯一原生适配 A2UI 的生产级前端框架 |
| Apache APISIX | 3.x LTS | Apache 2.0 | 开源网关，支持插件生态 |
| OpenHarness | HKUDS/openharness-ai | MIT | Python Agent Harness，工具/技能/记忆/多 Agent |
| uv | latest stable | Apache/MIT | BFF 与脚本；OpenHarness 服务镜像内同样使用 |
| Vite + React | 5.x / 18.x | MIT | 前端工程，pnpm 管理 |
| PostgreSQL | 16+ | PostgreSQL | 会话持久化（首期） |
| Redis | 7.x | BSD | 会话缓存 |
| 数仓 API | — | — | 问数数据源（经 MCP/HTTP 工具） |

> **注意**：开源生态中存在多个同名 "OpenHarness" 项目（Python HKUDS 版 vs TypeScript SDK 版）。本方案明确采用 **HKUDS/OpenHarness（Python，`openharness-ai`）**。

## 4. 四层架构

```text
┌─────────────────────────────────────────────────────────────────┐
│  用户终端                                                        │
│  · 独立站点  · 企微 H5  · ERP iframe                             │
└────────────────────────────┬────────────────────────────────────┘
                             │ HTTPS / SSE（dev/prod 均经网关）
┌────────────────────────────▼────────────────────────────────────┐
│  前端交互层 — Vite + React + CopilotKit                          │
│  · 四模式：standalone-web / wework-app / wework-bot / erp-embed-web │
│  · A2UI 渲染 · 会话 UI · Token 携带                              │
└────────────────────────────┬────────────────────────────────────┘
                             │
┌────────────────────────────▼────────────────────────────────────┐
│  统一网关层 — Apache APISIX                                      │
│  · 鉴权 · 限流(200+连接) · 路由 · SSE 无缓冲                      │
│  · Dashboard :9000 · Gateway :9080                               │
└────────────────────────────┬────────────────────────────────────┘
                             │
┌────────────────────────────▼────────────────────────────────────┐
│  协议适配层 — agent-bff（uv / Python）                            │
│  · CopilotKit AG-UI ↔ OpenHarness HTTP                           │
│  · 会话 API · 鉴权衔接 · SSE 头注入                               │
└────────────────────────────┬────────────────────────────────────┘
                             │ HTTP（内网）
┌────────────────────────────▼────────────────────────────────────┐
│  Agent 服务 — openharness-service（独立容器）                     │
│  · LLM（OpenAI 兼容）· Skills · MCP · 数仓 API · A2UI           │
└────────────────────────────┬────────────────────────────────────┘
                             │
┌────────────────────────────▼────────────────────────────────────┐
│  底层资源层                                                       │
│  · OpenAI 兼容 LLM · PostgreSQL · Redis · 数仓 API               │
│  · 企微 OAuth · ERP JWT 验签                                     │
└───────────────────────────────────────────────────────────────────┘
```

## 5. 各层职责

### 5.1 前端交互层（CopilotKit）

| 能力 | 说明 |
|------|------|
| 聊天基座 | 消息列表、输入框、流式打字效果，免自研 |
| A2UI 渲染 | 自动区分纯文本与结构化 UI 组件 |
| AG-UI 协议 | 与后端 SSE 事件流对齐（CopilotKit Runtime） |
| 会话状态 | threadId / conversationId 持久化策略由平台定义 |
| 安全边界 | 仅持有用户 Token，不暴露 LLM Key 与后端地址 |

**对比优势**

- vs Chatbot UI：原生 A2UI，生产级组件生态
- vs 自研 Lit/Web Components：零基座开发，迭代聚焦业务 Agent

### 5.2 统一网关层（APISIX）

| 能力 | 说明 |
|------|------|
| 唯一入口 | 所有 AI 流量经网关，禁止前端直连 OpenHarness |
| 鉴权 | openid-connect / jwt-auth / key-auth（按企业 SSO 选型） |
| 限流 | limit-req / limit-count，按租户/用户维度 |
| SSE 适配 | 关闭响应缓冲、长超时、禁用 gzip 聚合 |
| 可观测 | access log、prometheus、链路 ID 透传 |
| 管理 | APISIX Dashboard（:9000，生产必改默认密码） |

### 5.3 协议适配层（agent-bff）

| 能力 | 说明 |
|------|------|
| 协议翻译 | CopilotKit AG-UI SSE ↔ OpenHarness HTTP API |
| 会话管理 | 按 `user_id` 隔离，PostgreSQL 持久化 |
| 鉴权衔接 | 校验 APISIX 透传的 `X-User-Id` / JWT |
| 不持有 LLM Key | 密钥仅在 openharness-service |

### 5.4 Agent 服务层（openharness-service，独立部署）

| 能力 | 说明 |
|------|------|
| Harness 核心 | 工具调用、Skills、MCP、上下文、安全边界 |
| 首期场景 | 通用问答、问数（数仓 API）、MCP |
| LLM | OpenAI 兼容 API（`OPENAI_API_BASE`） |
| 输出形态 | 文本流 + A2UI JSON（经 BFF 转为 AG-UI SSE） |
| 扩展点 | Skills 目录挂载、MCP Server 配置 |
| 部署 | Docker Compose 独立服务，可水平扩容副本 |

### 5.5 底层资源层

| 资源 | 用途 |
|------|------|
| OpenAI 兼容 LLM API | 对话、问数推理 |
| 数仓 API | 问数查询（REST/GraphQL） |
| PostgreSQL | 会话历史 |
| Redis | 活跃会话缓存 |
| MinIO + pgvector | **二期**知识库 |
| 企微 / ERP 身份源 | 见 [08-embedding.md](08-embedding.md) |

**用户模型**：单企业多用户（非 SaaS 多租户），按 `user_id` 隔离数据。

## 6. 核心数据流

```mermaid
sequenceDiagram
    participant U as 用户
    participant F as CopilotKit
    participant G as APISIX
    participant B as agent-bff
    participant O as openharness-service
    participant L as LLM

    U->>F: 输入问题 / 点击 A2UI 组件
    F->>G: SSE/HTTP + Token + sessionId
    G->>G: 鉴权 / 限流 / 日志
    G->>B: 透传（无缓冲）
    B->>O: HTTP 调用 Harness
    O->>L: 推理 / MCP / Skills / 问数
    L-->>O: 流式 token / 工具结果
    O-->>B: Agent 事件流
    B-->>G: AG-UI SSE（含 A2UI）
    G-->>F: 实时透传
    F-->>U: 渲染文本 / A2UI 组件
    U->>F: UI 交互（二次请求，重复链路）
```

### 6.1 关键流式约束

1. APISIX 路由对 `/api/copilotkit/**` 启用 SSE 专用配置
2. 响应头 `X-Accel-Buffering: no`
3. `proxy_read_timeout` ≥ 3600s（长会话）
4. 上游 OpenHarness 同样禁止响应缓冲

## 7. APISIX 核心配置要点（设计级）

> 实现阶段写入 `deploy/apisix/`，此处仅列设计约束。

| 配置项 | 值/策略 | 原因 |
|--------|---------|------|
| proxy_buffering | off（SSE 路由） | 防止流式卡顿 |
| gzip | off（SSE 路由） | 防止聚合延迟 |
| proxy_read_timeout | 3600s | 长对话 |
| chunked_transfer_encoding | 按需 | CopilotKit Express Adapter 建议 |
| CORS | 仅允许前端域名 | 安全 |
| request-id | 注入 X-Request-Id | 全链路追踪 |

### 7.1 建议路由规划

| 路径前缀 | 上游 | 说明 |
|----------|------|------|
| `/api/copilotkit/*` | agent-bff | CopilotKit Runtime 主入口 |
| `/api/v1/knowledge/*` | agent-bff | **二期**知识库 |
| `/api/v1/auth/*` | agent-bff | 企微/ERP 鉴权 |
| `/api/health` | 各服务 | 健康检查 |
| `/api/admin/*` | 管理后台（可选） | 租户/Agent 配置 |

## 8. CopilotKit 对接要点（设计级）

| 配置项 | 开发模式 | 部署模式 |
|--------|----------|----------|
| `VITE_GATEWAY_URL` | `http://localhost:9080` | `https://ai.company.com` |
| `VITE_APP_MODE` | 见 `04-api-contract` 四端枚举 | 同左，= `X-APP-CODE` |
| 经 APISIX | **必须**（含 dev） | **必须** |
| Token 注入 | dev 可用 mock；嵌入模式见 08-embedding | 企微 OAuth / ERP JWT |

## 9. 方案优势摘要

| 维度 | 说明 |
|------|------|
| 分层解耦 | 各层独立扩容与发版 |
| 安全可控 | 密钥与 LLM 调用不出内网边界 |
| A2UI 原生 | 富交互无需自研组件协议 |
| 开源可商用 | 全栈 MIT/Apache，无供应商锁定 |
| 运维成熟 | APISIX Dashboard + 标准 K8s/Docker 部署 |

## 10. 生产落地检查清单（架构级）

- [ ] 网关默认密码已修改
- [ ] LLM API Key 仅存在于后端密钥管理
- [ ] SSE 路由经压测验证无缓冲
- [ ] 多租户隔离策略已定义
- [ ] 会话数据保留策略与合规审查
- [ ] 降级方案（LLM 不可用时的用户提示）
