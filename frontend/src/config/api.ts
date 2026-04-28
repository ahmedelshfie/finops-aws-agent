/**
 * API configuration for the FinOps application.
 * All API endpoints and configuration should be centralized here.
 */

export interface ApiConfig {
  baseUrl: string;
  agentRuntimeEndpointArn: string;
  cognitoDomain: string;
  region: string;
}

// Type-safe environment variable access
declare global {
  interface ImportMetaEnv {
    readonly VITE_AWS_REGION: string;
    readonly VITE_USER_POOL_ID: string;
    readonly VITE_USER_POOL_CLIENT_ID: string;
    readonly VITE_IDENTITY_POOL_ID: string;
    readonly VITE_COGNITO_DOMAIN: string;
    readonly VITE_COGNITO_REDIRECT_SIGN_IN: string;
    readonly VITE_COGNITO_REDIRECT_SIGN_OUT: string;
    readonly VITE_COGNITO_SCOPES: string;
    readonly VITE_AGENT_RUNTIME_ENDPOINT_ARN: string;
    readonly VITE_GATEWAY_URL: string;
  }

  interface ImportMeta {
    readonly env: ImportMetaEnv;
  }
}

const getBaseUrl = (): string => {
  // Use environment variable if available, otherwise construct from known patterns
  const gatewayUrl = import.meta.env.VITE_GATEWAY_URL;
  if (gatewayUrl) {
    return gatewayUrl;
  }
  
  // Default to empty - will use relative paths or be configured via env
  return '';
};

export const apiConfig: ApiConfig = {
  baseUrl: getBaseUrl(),
  agentRuntimeEndpointArn: import.meta.env.VITE_AGENT_RUNTIME_ENDPOINT_ARN ?? '',
  cognitoDomain: import.meta.env.VITE_COGNITO_DOMAIN ?? '',
  region: import.meta.env.VITE_AWS_REGION ?? 'us-east-1',
};

export const API_ENDPOINTS = {
  // MCP Gateway endpoints
  BILLING: '/mcp/billing',
  PRICING: '/mcp/pricing',
  KNOWLEDGE_BASE: '/mcp/knowledge-base',
  WORKFLOW: '/mcp/workflow',
  
  // Agent Runtime
  AGENT_INVOKE: '/agent/invoke',
} as const;

export const REQUEST_TIMEOUT_MS = 30000;
export const RETRY_ATTEMPTS = 3;
export const RETRY_DELAY_MS = 1000;
