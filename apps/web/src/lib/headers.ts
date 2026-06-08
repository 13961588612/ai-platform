import { getAppMode } from "./gateway";

/** Dev mock headers; production: set by APISIX after auth. */
export function getPlatformHeaders(): Record<string, string> {
  return {
    "X-APP-CODE": getAppMode(),
    "X-USER-ID": "dev-user-001",
  };
}
