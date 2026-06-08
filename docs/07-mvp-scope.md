# 首期 MVP 能力范围

> 更新日期：2026-06-08。并发目标：**100–200** 用户同时在线。

## 1. MVP 能力矩阵

| 能力 | 首期 | 实现层 | A2UI 场景 |
|------|------|--------|-----------|
| **通用问答** | ✅ | OpenHarness + BFF + CopilotKit | 文本流 |
| **Skills** | ✅ | OpenHarness Skills 子系统 | Skill 选择器、执行状态 Card |
| **问数** | ✅ | OpenHarness + **数仓 API**（经 MCP/工具） | Table、Chart、筛选 Form |
| **MCP 连接** | ✅ | OpenHarness MCP 集成 | 工具调用进度、结果可视化 |
| **知识库（RAG）** | ❌ **二期** | — | — |

## 2. 二期预留：知识库（本期不实现）

本期不做，但规格已确认，便于后续扩展：

| 项 | 约定 |
|----|------|
| 格式 | PDF、Word、Markdown |
| 单文件大小 | **≤ 20MB** |
| 技术栈（规划） | MinIO 存原文 + pgvector 向量检索 + Embedding（OpenAI 兼容 API） |

## 3. 不在首期（明确排除）

- 知识库 / RAG（移至二期）
- 多租户 SaaS、跨企业隔离
- Agent 市场 / 工作流编排
- IM Bot（企微走 H5 嵌入）
- 数仓 API 写操作（仅查询）
- K8s 部署（仅 Docker Compose）

## 4. 架构落点（OpenHarness 独立服务）

```text
CopilotKit (Vite) ──▶ APISIX ──▶ agent-bff ──▶ openharness-service
                                    │                    │
                                    ├── 会话持久化          ├── Skills
                                    └── 用户上下文          ├── MCP Clients
                                    │                    ├── 数仓 API 工具
                                    │                    └── LLM（OpenAI 兼容 API）
                                    │
                                    ├── PostgreSQL（会话）
                                    └── Redis（会话缓存）
```

> 首期 **不部署** MinIO、pgvector；二期知识库上线时再加入 compose。

### 4.1 BFF 与 OpenHarness 职责切分

| 职责 | agent-bff | openharness-service |
|------|-----------|---------------------|
| CopilotKit AG-UI / SSE | ✅ | ❌ |
| 用户鉴权校验 | ✅ | ❌ |
| 会话 CRUD、历史查询 | ✅ | ❌ |
| 知识库 | ❌ 二期 | ❌ 二期 |
| Agent 推理与工具编排 | 转发 | ✅ |
| Skills | ❌ | ✅ |
| MCP / 数仓 API 调用 | 审计日志 | ✅ |
| LLM API Key | ❌ | ✅（OpenAI 兼容） |

## 5. 各能力设计要点

### 5.1 通用问答

- 会话 `threadId` 绑定 `user_id`（APISIX 注入 `X-User-Id`）
- 历史消息存 PostgreSQL，Redis 缓存活跃会话
- LLM：**OpenAI 兼容 API**（`OPENAI_API_BASE` + `OPENAI_API_KEY`）

### 5.2 Skills（含 MCP 数据查询清单）

**已确认方案**：用 **Skills 文件** 描述 MCP 数据查询清单与使用规则；MCP 工具保留可执行 schema。

| 层级 | 职责 | 示例 |
|------|------|------|
| **MCP tools** | 可调用、参数 schema、执行 | `query_sales_metrics(dimensions, metrics, date_range)` |
| **Skills 文件** | 业务清单、选用规则、示例问法 | 有哪些指标/维度、什么场景用哪个 tool、口径说明 |

```text
services/openharness/config/skills/
├── general-chat/SKILL.md      # 通用对话，禁用数仓 MCP
└── data-query/SKILL.md      # 问数助手：MCP 查询清单 + 路由规则
```

**`data-query` Skill 建议包含**

- 可用 MCP 工具列表及业务含义（查询清单）
- 指标/维度口径说明（避免 LLM 乱编）
- 典型问法 → 推荐 tool 映射示例
- 必须携带 `userId`、`appCode` 的说明
- 结果展示指引（表格 vs 图表）

A2UI：Skill 列表、当前激活 Skill 标签。

> Skills 与 MCP 是**互补**：MCP 负责「能查什么、怎么调」；Skill 负责「业务上查什么、何时调」。

### 5.3 问数（数仓 API）

```text
用户自然语言 → OpenHarness 理解意图 → 调用数仓 API 工具/MCP
           → 解析 JSON 响应 → A2UI Table / Chart 展示
```

| 项 | 说明 |
|----|------|
| 数据源 | **企业数仓 REST/GraphQL API**（非直连数据库） |
| 接入方式 | **复用已有数仓 MCP Server**（OpenHarness 配置挂载，无需平台再封装一层 HTTP 工具） |
| 安全 | API Key / OAuth 仅存 OpenHarness 配置；BFF 记录审计日志 |
| 用户上下文 | 全链路透传 `X-USER-ID` + `X-APP-CODE`（APISIX 注入，MCP 侧鉴权） |
| 权限 | 数仓 MCP 按透传的 userId + appCode 做数据范围过滤 |
| 结果限制 | 默认最多 1000 行，超出提示缩小查询范围 |
| 脱敏 | 配置敏感字段脱敏规则 |

A2UI：`Table`（明细）、`BarChart`/`LineChart`（聚合）、`Form`（追问筛选条件）

### 5.4 MCP 连接

- 首期 MCP：**已有数仓 MCP Server**（必挂）；可选其他内部 MCP
- 平台侧工作：在 `services/openharness/config/mcp/` 配置连接，不写重复代理代码
- 工具调用：`TOOL_CALL_*` 事件 + A2UI 进度 Card
- 配置注入 OpenHarness 容器，不暴露前端

## 6. LLM 配置（已确认）

| 变量 | 说明 |
|------|------|
| `OPENAI_API_BASE` | OpenAI 兼容端点（官方或国内中转） |
| `OPENAI_API_KEY` | API 密钥，仅 openharness-service 持有 |
| `OPENAI_MODEL` | 如 `gpt-4o`、`deepseek-chat` 等兼容模型名 |

## 7. 并发与容量规划（100–200）

| 组件 | Compose 建议 | 说明 |
|------|--------------|------|
| APISIX | 1 实例 | 200 SSE 长连接 |
| agent-bff | 1 实例 4 worker | |
| openharness-service | 1–2 实例 | 可按 CPU 扩容 |
| PostgreSQL | 1 实例 | 仅会话，无向量索引 |
| Redis | 1 实例 | 会话热数据 |

| 网关限流 | 值 |
|----------|-----|
| 每用户 SSE 并发 | 2 |
| 每用户 API QPS | 10 |
| 全局 SSE 连接 | 250 |

## 8. MVP 验收标准

- [ ] 独立站点可多轮对话，流式无卡顿（OpenAI 兼容 API）
- [ ] 至少 2 个 Skills 可切换并生效
- [ ] 问数：自然语言 → 数仓 API → A2UI 表格/图表
- [ ] MCP：数仓 MCP 工具调用成功
- [ ] A2UI：Table + Form + 按钮交互闭环
- [ ] 企微 H5 与 ERP iframe 嵌入可用
- [ ] 100 并发 SSE 稳定 30 分钟

## 9. POC 阶段顺序

```text
Phase 0 — 骨架联通
  └─ APISIX + BFF + OpenHarness + PostgreSQL + Redis

Phase 1 — 通用问答 SSE
  └─ CopilotKit ↔ BFF ↔ OpenHarness ↔ OpenAI 兼容 API

Phase 2 — A2UI + 问数
  └─ 数仓 API MCP（或 mock）→ Table + Chart + Form

Phase 3 — Skills + MCP 完善
  └─ 多 Skill 路由 + 真实数仓 API

Phase 4 — 嵌入
  └─ 企微 OAuth + ERP iframe

Phase 5 — 知识库（二期，本期跳过）
  └─ MinIO + pgvector + PDF/Word/Markdown ≤20MB
```
