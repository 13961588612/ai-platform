import { CopilotChat } from "@copilotkit/react-ui";

export function StandaloneWebApp() {
  return (
    <div className="mode-layout">
      <header className="app-header">
        <h1>企业 AI 助手</h1>
        <p>独立站 · standalone-web</p>
      </header>
      <main className="chat-panel">
        <CopilotChat
          labels={{
            title: "AI 助手",
            initial: "你好，我是企业 AI 助手。可以问我任何问题，或尝试问数查询。",
          }}
        />
      </main>
    </div>
  );
}
