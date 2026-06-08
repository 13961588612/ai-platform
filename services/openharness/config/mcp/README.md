# MCP 配置

将数仓 MCP Server 连接配置放在此目录（Phase 1+）。

示例环境变量（在 `.env.local` 或 compose 中配置）：

```env
# MCP_SERVER_DW_COMMAND=uv
# MCP_SERVER_DW_ARGS=run,path/to/dw-mcp-server
```

OpenHarness 服务启动时加载 MCP 客户端并暴露给 Agent 运行时。
