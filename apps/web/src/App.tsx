import { ErpEmbedApp } from "./modes/erp-embed-web/App";
import { StandaloneWebApp } from "./modes/standalone-web/App";
import { WeworkAppShell } from "./modes/wework-app/App";
import { WeworkBotPlaceholder } from "./modes/wework-bot/App";
import { getAppMode } from "./lib/gateway";

export function App() {
  switch (getAppMode()) {
    case "wework-app":
      return <WeworkAppShell />;
    case "wework-bot":
      return <WeworkBotPlaceholder />;
    case "erp-embed-web":
      return <ErpEmbedApp />;
    case "standalone-web":
    default:
      return <StandaloneWebApp />;
  }
}
