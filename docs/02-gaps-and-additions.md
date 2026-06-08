# 补充项与缺口分析

本文档基于已敲定的 CopilotKit + APISIX + OpenHarness 方案，列出**原设计文档未覆盖但生产落地必需**的模块，以及建议在需求完全确定前拍板的事项。

## 1. 必须补充的模块

### 1.1 agent-bff 协议适配层（高优先级）✅ 已确认

**决策**：OpenHarness **独立服务**；BFF 经 HTTP 调用，负责 CopilotKit AG-UI SSE 协议翻译。

| 职责 | agent-bff | openharness-service |
|------|-----------|---------------------|
| 协议翻译 | ✅ | ❌ |
| 知识库 RAG | ❌ 二期 | — |
| Skills / MCP / 问数 | ❌ | ✅ |
| LLM Key | ❌ | ✅ |

> 仍是 POC 最高风险集成点，见 [07-mvp-scope.md](07-mvp-scope.md)。

### 1.2 环境管理与模式切换 ✅ 已确认

| 项 | 决策 |
|----|------|
| Python | **uv**（BFF + OpenHarness 服务） |
| 前端 | **Vite + React + pnpm** |
| 开发环境 | **Windows**，`dev.ps1` 主入口 |
| 网关 | dev/prod **均经 APISIX**，无旁路模式 |
| 部署 | **Docker Compose** |

详见 [03-dev-deploy-environment.md](03-dev-deploy-environment.md)。

### 1.3 身份认证与多端嵌入 ⚠️ 部分确认

| 入口 | 鉴权方式 |
|------|----------|
| 独立站点 | 企微 OAuth（倾向） |
| 企微 H5 | 企微 JS-SDK + OAuth |
| ERP iframe | 宿主 postMessage 传 ERP JWT |

**用户模型**：单企业多用户（非 SaaS 多租户）。

详见 [08-embedding.md](08-embedding.md)。独立站点登录细节、ERP JWT 验签方式仍待 P1 确认。

### 1.4 会话与状态持久化

| 数据 | 候选存储 | 说明 |
|------|----------|------|
| 对话历史 | PostgreSQL / Redis | 合规留存、审计 |
| 向量记忆 | pgvector / Qdrant / Milvus | OpenHarness 长期记忆 |
| 文件附件 | MinIO / S3 | 用户上传、Agent 产出 |
| 会话元数据 | PostgreSQL | 租户、用户、Agent 类型 |

**待决**：留存周期、是否支持导出/删除（GDPR/个保法）。

### 1.5 多用户模型 ✅ 已确认（非多租户）

- 单企业内 **100–200 并发**，按 `user_id` 隔离会话
- 知识库整体二期；规格 PDF/Word/Markdown ≤20MB
- 问数对接数仓 API（非直连 DB）
- 网关限流按用户维度，见 [07-mvp-scope.md](07-mvp-scope.md) 容量表

### 1.6 LLM Provider 抽象

OpenHarness 支持多 Provider，平台层需统一：

- 企业内部模型网关地址（OpenAI 兼容）
- 模型路由策略（成本 / 能力 / 租户配额）
- Fallback 与熔断
- 敏感数据是否允许出网

### 1.7 可观测性（超越 APISIX access log）

| 组件 | 工具候选 |
|------|----------|
| 指标 | Prometheus + Grafana |
| 日志 | Loki / ELK |
| 链路 | OpenTelemetry（网关 → BFF → OpenHarness → LLM） |
| Agent 追踪 | OpenHarness 内置 trace + Langfuse（可选） |
| 告警 | Alertmanager / 企业 IM Webhook |

### 1.8 安全与合规

- 输入/output 内容审核（敏感词、PII 脱敏）
- 工具调用审批流（高风险操作需人工 confirm）
- 审计日志（谁、何时、调用了什么工具）
- 网络安全：内网部署、mTLS（服务间）
- 依赖漏洞扫描（uv + pip-audit / Trivy）

### 1.9 CI/CD 与版本策略

- Git 分支模型（main + release）
- 镜像构建与 semver 标签
- 蓝绿/金丝雀发布（Agent 后端敏感）
- 配置即代码：APISIX 路由导出为 YAML/GitOps

### 1.10 前端工程化

原方案聚焦 CopilotKit，还需明确：

| 项 | 建议 |
|----|------|
| 框架 | Next.js 或 Vite + React（CopilotKit 官方示例倾向 React） |
| 包管理 | pnpm（与 uv 对称，前后端各自锁定） |
| 主题 | 企业品牌定制、暗色模式 |
| 嵌入 | iframe / SDK 供 OA/业务系统嵌入 |
| 国际化 | 中英文（企业场景常见） |

## 2. 建议补充但可二期

| 模块 | 说明 |
|------|------|
| Agent 市场 / 模板 | 预置运维、HR、研发助手 |
| 工作流编排 | 与 n8n / Temporal 集成 |
| 批处理任务 | 异步 Agent 任务队列 |
| IM 通道 | 飞书/钉钉/企微 Bot（OpenHarness ohmo 已有参考） |
| Admin 控制台 | 租户管理、用量报表、Skills 配置 |
| 评测体系 | Agent 回归测试、golden dataset |

## 3. 技术风险与缓解

| 风险 | 影响 | 缓解 |
|------|------|------|
| OpenHarness ↔ CopilotKit 协议不匹配 | 阻塞集成 | 尽早 POC BFF |
| APISIX SSE 缓冲 | 流式体验差 | 专项路由配置 + 压测 |
| OpenHarness 版本迭代快 | API  breaking | 锁定版本 + 适配层隔离 |
| A2UI 规范演进 | 前端渲染异常 | 锁定 CopilotKit + A2UI 版本 |
| 长连接网关超时 | 对话中断 | 调大超时 + 心跳机制 |

## 4. POC 验证顺序（建议）

```text
Phase 0 — 协议打通（1–2 周）
  └─ OpenHarness 最小 Harness + BFF + CopilotKit 单轮对话 SSE

Phase 1 — 网关接入（3–5 天）
  └─ APISIX 路由 + 鉴权 mock + SSE 无缓冲验证

Phase 2 — A2UI 富交互（1 周）
  └─ 至少 2 个 A2UI 组件闭环（表单提交 → Agent 执行）

Phase 3 — 环境与部署（3–5 天）
  └─ uv 工作流 + dev/prod compose + 健康检查

Phase 4 — 企业特性（按优先级）
  └─ SSO / 多租户 / 审计 / 监控
```

## 5. 与原方案对照：已覆盖 vs 待补充

| 原方案章节 | 状态 | 补充文档 |
|------------|------|----------|
| 四层架构 | ✅ 已覆盖 | 01-architecture.md |
| 数据流 | ✅ 已覆盖 | 01-architecture.md |
| APISIX 配置要点 | ⚠️ 概要 | 本文 1.7 + 03 部署细节 |
| CopilotKit 对接 | ⚠️ 概要 | 04-api-contract.md |
| BFF 适配层 | ❌ 缺失 | 本文 1.1 |
| uv / 环境切换 | ❌ 缺失 | 03-dev-deploy-environment.md |
| SSO / 多租户 | ❌ 缺失 | 本文 1.3 / 1.5 |
| 持久化 | ❌ 缺失 | 本文 1.4 |
| 可观测 / 安全 | ❌ 缺失 | 本文 1.7 / 1.8 |
| 项目结构 | ❌ 缺失 | 05-project-structure.md |
