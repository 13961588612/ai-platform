import { CopilotKit } from "@copilotkit/react-core";
import { StrictMode } from "react";
import { createRoot } from "react-dom/client";

import { App } from "./App";
import { getAppEnv, getRuntimeUrl } from "./lib/gateway";
import { getPlatformHeaders } from "./lib/headers";

import "@copilotkit/react-ui/styles.css";
import "./index.css";

const root = document.getElementById("root");

if (!root) {
  throw new Error("Root element not found");
}

createRoot(root).render(
  <StrictMode>
    <CopilotKit runtimeUrl={getRuntimeUrl()} headers={getPlatformHeaders()}>
      {getAppEnv() === "dev" && <div className="env-badge">DEV</div>}
      <App />
    </CopilotKit>
  </StrictMode>,
);
