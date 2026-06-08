# 多端方案（独立站 + 企微 APP + 企微机器人 + ERP）

## 1. 部署形态总览

同一套 `apps/web`（Vite + React + CopilotKit），四种构建模式与 `X-APP-CODE` **一一对应**：

| VITE_APP_MODE | X-APP-CODE | 入口 | 鉴权 |
|---------------|------------|------|------|
| `standalone-web` | `standalone-web` | 独立站 `https://ai.company.com` | 企微扫码 OAuth / 企业账号 |
| `wework-app` | `wework-app` | 企业微信 APP（工作台 H5 / 侧边栏） | 企微 OAuth + JS-SDK |
| `wework-bot` | `wework-bot` | 企业微信机器人（群聊/单聊） | 企微回调 + 机器人鉴权 |
| `erp-embed-web` | `erp-embed-web` | ERP iframe 嵌入 | 宿主 postMessage + ERP JWT |

```text
                         ┌─────────────────────────────────┐
                         │         apps/web (Vite)            │
                         └───────────────┬───────────────────┘
                                         │ 均经 APISIX
     ┌──────────────┬─────────────────────┼─────────────────────┬──────────────┐
     ▼              ▼                     ▼                     ▼              │
独立站浏览器    企微 APP WebView      企微机器人回调          ERP iframe        │
standalone-web  wework-app           wework-bot            erp-embed-web       │
```

**原则**：四端共用网关与后端；鉴权后 APISIX/BFF 注入 `X-USER-ID` + `X-APP-CODE`（固定枚举，禁止客户端伪造）。

## 2. 独立站 Web（standalone-web）

### 2.1 访问路径

- 浏览器访问 `https://ai.company.com`
- APISIX 托管静态资源 + 反代 `/api/*`

### 2.2 鉴权流程

```text
用户 → 登录页 → 企微扫码 OAuth（或企业账号）
     → BFF 换 token → JWT
     → APISIX 注入 X-USER-ID、X-APP-CODE=standalone-web
     → CopilotKit 请求网关
```

### 2.3 环境变量

```env
VITE_APP_MODE=standalone-web
VITE_GATEWAY_URL=https://ai.company.com
VITE_AUTH_PROVIDER=wework
```

### 2.4 特点

- 完整 CopilotKit + A2UI 体验（四端中功能最全）
- 适合 PC 浏览器深度使用、问数图表展示
- 与嵌入端共用会话用户体系（同一 `X-USER-ID`）

## 3. 企业微信 APP（wework-app）

### 3.1 接入形态

| 形态 | 说明 |
|------|------|
| 自建应用 H5 | 工作台打开网页 ✅ |
| 侧边栏 | 聊天侧边栏入口 ✅ |
| 小程序 | 首期不做 |

### 3.2 鉴权流程

```text
企微 WebView 打开 H5
  → wx.qy JS-SDK 签名（BFF /api/v1/auth/wework/jsconfig）
  → 获取企微 userId → 映射 X-USER-ID
  → APISIX 注入 X-APP-CODE=wework-app
```

### 3.3 环境变量

```env
VITE_APP_MODE=wework-app
VITE_GATEWAY_URL=https://ai.company.com
VITE_WEWORK_CORP_ID=
```

## 4. 企业微信机器人（wework-bot）

### 4.1 接入形态

- 群聊 @机器人 或 单聊机器人会话
- 企微回调 → BFF `/api/v1/wework/bot/callback`

### 4.2 上下文

| 项 | 值 |
|----|-----|
| `X-USER-ID` | 企微成员 UserId → 内部用户 ID |
| `X-APP-CODE` | 恒为 `wework-bot` |

复杂 A2UI 可回复链接，引导打开 `standalone-web` 或 `wework-app` 查看。

### 4.3 环境变量

```env
WEWORK_BOT_TOKEN=
WEWORK_BOT_ENCODING_AES_KEY=
```

## 5. ERP 嵌入 Web（erp-embed-web）

### 5.1 嵌入方式

```html
<iframe
  src="https://ai.company.com/embed?mode=erp-embed-web"
  sandbox="allow-scripts allow-same-origin allow-forms"
/>
```

### 5.2 postMessage 与上下文

ERP 宿主传入 JWT → BFF 验签 → 注入 `X-USER-ID`、`X-APP-CODE=erp-embed-web`。

```env
VITE_APP_MODE=erp-embed-web
VITE_EMBED_ALLOWED_ORIGINS=https://erp.company.com
```

## 6. APISIX 路由（统一）

| 路径 | 上游 | 说明 |
|------|------|------|
| `/` | web | 独立站 SPA |
| `/embed` | web | ERP 嵌入入口 |
| `/api/copilotkit` | agent-bff | SSE |
| `/api/v1/auth/*` | agent-bff | 各端鉴权 |
| `/api/v1/wework/bot/*` | agent-bff | 企微机器人回调 |

## 7. 前端代码组织（规划）

```text
apps/web/src/modes/
├── standalone-web/   # 独立站、登录页
├── wework-app/       # 企微 APP H5
├── wework-bot/       # 机器人相关页（可选）
└── erp-embed-web/    # ERP iframe
```

## 8. 验收清单

- [ ] `standalone-web`：浏览器登录 → 对话 → 问数 → A2UI
- [ ] `wework-app`：工作台 H5 免登 → 对话
- [ ] `wework-bot`：@机器人问数，带 `wework-bot` 调 MCP
- [ ] `erp-embed-web`：iframe + postMessage → 带 ERP context 问数
- [ ] 四端 `X-APP-CODE` 均为固定枚举，伪造被拒绝
