import { useEffect } from "react";

import { CopilotChat } from "@copilotkit/react-ui";

export function ErpEmbedApp() {
  useEffect(() => {
    const handler = (event: MessageEvent) => {
      if (event.data?.type !== "AI_PLATFORM_INIT") return;
      // Phase 4: verify token via BFF and store session
      console.info("ERP init payload received", event.data.payload);
    };

    window.addEventListener("message", handler);
    return () => window.removeEventListener("message", handler);
  }, []);

  return (
    <div className="mode-layout compact embed">
      <CopilotChat labels={{ title: "ERP 助手", initial: "ERP 嵌入模式（erp-embed-web）" }} />
    </div>
  );
}
