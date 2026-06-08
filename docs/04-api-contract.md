# API 契约草案

> **状态：设计稿** — 需求确认前不作为实现依据，POC 后可能调整。

## 1. 设计原则

1. 前端**仅**访问 APISIX 暴露的地址
2. CopilotKit Runtime 遵循 **AG-UI** SSE 事件协议
3. BFF 负责将 OpenHarness 输出映射为 AG-UI 事件
4. 所有业务 API 携带 `X-Request-Id` 便于追踪

## 2. 端点总览

| 方法 | 路径 | 调用方 | 说明 |
|------|------|--------|------|
| POST | `/api/copilotkit` | CopilotKit | Runtime 主入口（SSE 响应） |
| GET | `/api/health` | 探针 | 聚合健康状态 |
| GET | `/api/health/live` | K8s liveness | |
| GET | `/api/health/ready` | K8s readiness | |
| GET | `/api/v1/sessions` | 前端（可选） | 会话列表 |
| GET | `/api/v1/sessions/{id}` | 前端（可选） | 会话详情 |
| POST | `/api/v1/knowledge/documents` | 前端 | **二期**上传知识库 |
| POST | `/api/v1/knowledge/search` | BFF | **二期**向量检索 |
| GET | `/api/v1/auth/wework/jsconfig` | 企微 H5 | JS-SDK 签名 |
| POST | `/api/v1/auth/wework/login` | 企微 H5 | code 换 JWT |
| POST | `/api/v1/auth/erp/verify` | ERP 嵌入 | 校验宿主 JWT |

## 3. CopilotKit Runtime 主接口

### 3.1 请求

```http
POST /api/copilotkit HTTP/1.1
Host: ai.company.com
Authorization: Bearer <user_jwt>
Content-Type: application/json
Accept: text/event-stream
X-Request-Id: <uuid>
```

```json
{
  "threadId": "thread_abc123",
  "runId": "run_xyz",
  "messages": [
    {
      "role": "user",
      "content": "帮我查一下本周部署情况"
    }
  ],
  "agentId": "default",
  "context": {},
  "forwardedProps": {}
}
```

### 3.2 响应（SSE）

```http
HTTP/1.1 200 OK
Content-Type: text/event-stream
Cache-Control: no-cache
Connection: keep-alive
X-Accel-Buffering: no
```

事件类型（对齐 AG-UI，具体以 CopilotKit 版本文档为准）：

| 事件 | 用途 |
|------|------|
| `RUN_STARTED` | 运行开始 |
| `TEXT_MESSAGE_START` / `CONTENT` / `END` | 流式文本 |
| `TOOL_CALL_START` / `ARGS` / `END` | 工具调用 |
| `TOOL_CALL_RESULT` | 工具结果 |
| `STATE_DELTA` | 状态更新 |
| `A2UI_*` 或自定义扩展 | 富交互组件 payload |
| `RUN_FINISHED` | 运行结束 |
| `RUN_ERROR` | 错误 |

### 3.3 A2UI 载荷示例（概念）

```json
{
  "type": "a2ui_component",
  "component": "Card",
  "props": {
    "title": "本周部署",
    "children": [
      {
        "component": "Table",
        "props": {
          "columns": ["服务", "版本", "状态"],
          "rows": [["api-gateway", "1.2.3", "成功"]]
        }
      },
      {
        "component": "Button",
        "props": { "label": "查看详情", "action": "view_deploy_detail" }
      }
    ]
  }
}
```

> **待 POC 确认**：A2UI 事件是嵌入 AG-UI 标准事件还是 CopilotKit 扩展字段。

## 4. A2UI 交互回传

用户点击 A2UI 组件后，CopilotKit 将 action 编码进下一轮 `messages` 或 `context`：

```json
{
  "role": "user",
  "content": "",
  "metadata": {
    "a2ui_action": {
      "componentId": "btn_detail",
      "action": "view_deploy_detail",
      "payload": { "deployId": "dpl_001" }
    }
  }
}
```

BFF 需解析 `a2ui_action` 并映射为 OpenHarness 工具调用或用户消息。

## 5. 用户上下文透传（已确认）

### 5.1 请求头（全链路透传）

| 头 | 设置方 | 说明 |
|----|--------|------|
| `X-USER-ID` | APISIX 鉴权后注入（**禁止客户端伪造**） | 企业内部用户唯一标识 |
| `X-APP-CODE` | APISIX 或 BFF 鉴权后注入 | 来源应用，见下表（**固定枚举**） |
| `Authorization` | 客户端 | JWT（各端鉴权方式不同） |
| `X-Request-Id` | APISIX | 链路 ID |
| `X-Forwarded-For` | APISIX | 客户端 IP |

```text
前端/嵌入页 → APISIX（鉴权 + 注入 X-USER-ID、X-APP-CODE）
           → agent-bff（校验 + 写入 OpenHarness 请求 context）
           → openharness-service（调用 MCP 时带入工具参数或 metadata）
           → 数仓 MCP Server（按 user + app 做权限/数据范围过滤）
```

### 5.2 X-APP-CODE 枚举（已确认）

| X-APP-CODE | 场景 | 说明 |
|------------|------|------|
| `standalone-web` | 独立站 Web | 独立域名浏览器访问，如 `https://ai.company.com` |
| `wework-app` | 企业微信 APP | 企微工作台 H5 / 自建应用 WebView |
| `wework-bot` | 企业微信机器人 | 群聊/单聊机器人会话入口 |
| `erp-embed-web` | ERP 嵌入 Web | 公司 ERP 系统 iframe 内嵌 |

前端构建模式 `VITE_APP_MODE` 与上表 **一一对应**（同名字符串）。

**注入规则**

- 由 APISIX/BFF 在鉴权通过后写入，值必须为上表四者之一
- 客户端不得自行设置；网关需剥离外部传入的 `X-APP-CODE`
- 数仓 MCP 按 `X-USER-ID` + `X-APP-CODE` 组合做权限与审计

### 5.3 BFF → OpenHarness 上下文载荷（规划）

```json
{
  "userContext": {
    "userId": "<X-USER-ID>",
    "appCode": "<X-APP-CODE>",
    "requestId": "<X-Request-Id>"
  }
}
```

OpenHarness / MCP 调用时将 `userContext` 合并进工具参数，或由 MCP Server 从会话 metadata 读取。

### 5.4 安全约束

- `X-USER-ID`、`X-APP-CODE` 仅由 **APISIX 或 BFF** 在鉴权通过后写入，上游需剥离客户端同名头
- 数仓 MCP 必须以透传的 `userId` 做权限校验，不信任 LLM 生成的用户标识

## 6. 健康检查

### 6.1 `GET /api/health`

```json
{
  "status": "ok",
  "version": "0.1.0",
  "env": "dev",
  "checks": {
    "database": "ok",
    "openharmess": "ok",
    "llm_provider": "ok"
  }
}
```

### 6.2 失败语义

| HTTP | 场景 |
|------|------|
| 200 | 全部 ok 或 degraded（非关键依赖失败） |
| 503 | 关键依赖不可用（ready 探针失败） |

## 7. 错误格式（统一）

```json
{
  "error": {
    "code": "AGENT_TIMEOUT",
    "message": "Agent 执行超时",
    "requestId": "req_abc",
    "details": {}
  }
}
```

| code | HTTP | 说明 |
|------|------|------|
| `UNAUTHORIZED` | 401 | Token 无效 |
| `FORBIDDEN` | 403 | 无权限访问 Agent |
| `RATE_LIMITED` | 429 | APISIX 限流 |
| `AGENT_ERROR` | 500 | OpenHarness 内部错误 |
| `AGENT_TIMEOUT` | 504 | 超长推理 |

## 8. 版本策略

- URL 前缀：`/api/copilotkit` 暂不版本化（跟随 CopilotKit 官方）
- 业务 REST：`/api/v1/*`
- 破坏性变更：递增 v2，v1 保留至少一个发布周期

## 9. BFF → OpenHarness 内部 API（规划）

> OpenHarness 独立服务，仅内网可达。

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/v1/agent/run` | 发起 Agent 运行（流式响应） |
| GET | `/v1/health` | 健康检查 |
| GET | `/v1/skills` | 可用 Skills 列表 |

请求头携带 `X-User-Id`、`X-Request-Id`、业务 `context`（ERP 嵌入场景）。

## 10. 待 POC 验证项

- [ ] CopilotKit 版本对应的 AG-UI 事件完整列表
- [ ] OpenHarness 独立服务 HTTP 包装方式与流式协议
- [ ] A2UI 组件集：Table、Form、Chart（问数）
- [ ] 数仓 API MCP 工具与真实接口联调
- [ ] threadId ↔ OpenHarness session 映射
- [ ] 企微 JS-SDK 签名接口联调
- [ ] ERP postMessage Token 验签
