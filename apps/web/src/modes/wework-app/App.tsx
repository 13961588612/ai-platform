import { CopilotChat } from "@copilotkit/react-ui";

export function WeworkAppShell() {
  return (
    <div className="mode-layout compact">
      <CopilotChat labels={{ title: "企微助手", initial: "企微 APP 模式（wework-app）" }} />
    </div>
  );
}
