# 待确认需求清单

> 更新日期：2026-06-08

## 1. 产品范围

| # | 问题 | 决策 |
|---|------|------|
| Q1 | 首期并发预期？ | ✅ **100–200** |
| Q2 | 首期 Agent 场景？ | ✅ **通用问答 + Skills + 问数 + MCP**（**知识库二期**） |
| Q3 | A2UI 作为 MVP？ | ✅ **是** |
| Q4 | 入口方式？ | ✅ 独立站 + 企微 APP + 企微机器人 + ERP iframe |

## 2. 技术集成

| # | 问题 | 决策 |
|---|------|------|
| Q5 | OpenHarness 集成？ | ✅ **独立服务** |
| Q6 | 前端框架？ | ✅ **Vite + React + pnpm** |
| Q7 | CopilotKit 版本？ | ⬜ POC 时锁定 minor |
| Q8 | LLM 来源？ | ✅ **公有云 OpenAI 兼容 API** |
| Q9 | 模型网关？ | ✅ **OpenHarness 直连**（`OPENAI_API_BASE`），BFF 不持 Key |

## 3. 身份与安全

| # | 问题 | 决策 |
|---|------|------|
| Q10 | SSO？ | ⚠️ 企微 OAuth（嵌入）；独立站/ERP 细节待细化 |
| Q11 | 多租户？ | ✅ **单企业多用户** |
| Q12 | 工具审批？ | ⬜ 待定（数仓写操作建议拒绝或审批） |
| Q13 | 对话留存？ | ⬜ 待定 |

## 4. 基础设施

| # | 问题 | 决策 |
|---|------|------|
| Q14 | 部署？ | ✅ **Docker Compose** |
| Q15 | 数据库？ | ✅ **PostgreSQL**（首期仅会话，无 pgvector） |
| Q16 | 向量库？ | ✅ **二期**（知识库上线时加 pgvector） |
| Q17 | 对象存储？ | ✅ **二期**（知识库 MinIO；首期不部署） |
| Q18 | 监控？ | ⬜ 待定 |

## 5. 开发与协作

| # | 问题 | 决策 |
|---|------|------|
| Q19 | pnpm？ | ✅ **是** |
| Q20 | Windows 开发？ | ✅ **是** |
| Q21 | 旁路网关？ | ✅ **不要** |
| Q22 | CI/CD？ | ⬜ 待定 |

## 6. 问数与知识库（专项）

| # | 问题 | 决策 |
|---|------|------|
| Q23 | 问数数据源？ | ✅ **数仓 API 已由 MCP Server 封装**（OpenHarness 直接挂载该 MCP） |
| Q24 | 知识库首期？ | ✅ **不做**（二期） |
| Q25 | 知识库规格（二期）？ | ✅ PDF/Word/Markdown，单文件 **≤ 20MB** |

---

## 7. 决策记录

### 2026-06-08 首期产品与技术栈

- 100–200 并发；Vite+React+pnpm；OpenHarness 独立服务；Docker Compose；全链路 APISIX。

### 2026-06-08 嵌入渠道

- 独立站 + 企微 H5 + ERP iframe。详见 [08-embedding.md](08-embedding.md)。

### 2026-06-08 用户模型

- 单企业多用户，按 `user_id` 隔离会话。

### 2026-06-08 LLM 与问数

- **LLM**：OpenAI 兼容 API，Key 仅配置在 openharness-service。
- **问数**：数仓数据 API **已用 MCP 封装**；OpenHarness 作为 MCP Client 挂载即可，无需在平台内重复封装 HTTP 工具层。
- **知识库**：**首期不做**；二期支持 PDF/Word/Markdown，单文件 20MB，技术栈 MinIO + pgvector。

### 2026-06-08 数仓 MCP 复用

- **决策**：沿用现有数仓 MCP Server，不新建 BFF 侧 API 代理。
- **理由**：职责清晰、与 OpenHarness 能力对齐、问数逻辑集中在 MCP 工具定义中。
- **注意**：用户身份透传、工具描述质量、A2UI 渲染仍在平台层完成。

### 2026-06-08 用户上下文与 Skills 分工

- **用户上下文**：全链路透传 `X-APP-CODE` + `X-USER-ID`（APISIX 鉴权后注入，禁止客户端伪造）。
- **问数清单**：在 **Skills 文件**（如 `data-query/SKILL.md`）中说明 MCP 数据查询清单、口径与 tool 选用规则。
- **分工**：MCP tools = 可执行能力；Skills = 业务语义与查询清单（互补，不重复造 HTTP 层）。

### 2026-06-08 X-APP-CODE 枚举

| 值 | 场景 |
|----|------|
| `standalone-web` | 独立站 Web |
| `wework-app` | 企业微信 APP |
| `wework-bot` | 企业微信机器人 |
| `erp-embed-web` | ERP iframe 嵌入 |

### 后续补充：独立站

- **决策**：增加 `standalone-web`，浏览器独立域名访问，鉴权建议企微扫码 OAuth。
- **与嵌入关系**：四端共用后端；独立站承担完整 A2UI 体验，机器人可引流至此。

---

## 8. 仍待确认

| 优先级 | 问题 | 建议 |
|--------|------|------|
| P1 | 企微独立站登录 | 企微 OAuth 统一 |
| P1 | ERP JWT 验签 | 宿主 postMessage + 共享密钥 |
| P1 | 数仓 MCP tools schema | 提供 MCP 工具定义（与 Skills 清单对齐） |
| ~~P1~~ | ~~X-APP-CODE 枚举~~ | ✅ `standalone-web` / `wework-app` / `wework-bot` / `erp-embed-web` |
| P2 | Q12 工具审批 | 数仓仅只读查询，自动执行 |
| P2 | Q13 对话留存 | 90 天 |
| P3 | Q18 监控 | Prometheus + Grafana |

---

## 9. 下一步

1. ~~首轮需求确认~~ ✅
2. ~~LLM / 问数 / 知识库范围~~ ✅
3. ~~X-APP-CODE 四端枚举~~ ✅
4. ~~Phase 0 脚手架~~ ✅
5. Phase 1：OpenAI 兼容 API + CopilotKit 完整 AG-UI + 数仓 MCP 挂载
6. 确认 P1：ERP JWT 验签、数仓 MCP tools schema
