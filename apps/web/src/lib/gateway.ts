const DEFAULT_GATEWAY = "http://localhost:9080";

export function getGatewayUrl(): string {
  return import.meta.env.VITE_GATEWAY_URL || DEFAULT_GATEWAY;
}

export function getRuntimeUrl(): string {
  return `${getGatewayUrl()}/api/copilotkit`;
}

export function getAppMode(): string {
  return import.meta.env.VITE_APP_MODE || "standalone-web";
}

export function getAppEnv(): string {
  return import.meta.env.VITE_APP_ENV || "dev";
}
