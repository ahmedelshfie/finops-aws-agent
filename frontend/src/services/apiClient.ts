/**
 * API client for communicating with the FinOps backend services.
 * Handles authentication, retries, and error handling.
 */

import { apiConfig, API_ENDPOINTS, REQUEST_TIMEOUT_MS, RETRY_ATTEMPTS, RETRY_DELAY_MS } from '../config/api';
import type { BillingData, PricingData, KbResponse, KbSearchRequest, KbIngestRequest, WorkflowReportData } from '../types';

export class ApiClientError extends Error {
  constructor(
    message: string,
    public status?: number,
    public detail?: string
  ) {
    super(message);
    this.name = 'ApiClientError';
  }
}

const createHeaders = (accessToken?: string): HeadersInit => {
  const headers: HeadersInit = {
    'Content-Type': 'application/json',
  };
  
  if (accessToken) {
    headers['Authorization'] = `Bearer ${accessToken}`;
  }
  
  return headers;
};

const delay = (ms: number): Promise<void> => new Promise(resolve => setTimeout(resolve, ms));

const fetchWithRetry = async <T>(
  url: string,
  options: RequestInit,
  accessToken?: string
): Promise<T> => {
  let lastError: Error | null = null;
  
  for (let attempt = 0; attempt < RETRY_ATTEMPTS; attempt++) {
    try {
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);
      
      const response = await fetch(url, {
        ...options,
        headers: createHeaders(accessToken),
        signal: controller.signal,
      });
      
      clearTimeout(timeoutId);
      
      if (!response.ok) {
        const errorBody = await response.text().catch(() => '');
        throw new ApiClientError(
          `HTTP ${response.status}: ${response.statusText}`,
          response.status,
          errorBody
        );
      }
      
      const data = await response.json();
      return data as T;
    } catch (error) {
      lastError = error instanceof Error ? error : new Error('Unknown error');
      
      // Don't retry on abort or client errors (4xx)
      if (lastError.name === 'AbortError' || (lastError instanceof ApiClientError && lastError.status && lastError.status >= 400 && lastError.status < 500)) {
        break;
      }
      
      if (attempt < RETRY_ATTEMPTS - 1) {
        await delay(RETRY_DELAY_MS * Math.pow(2, attempt));
      }
    }
  }
  
  throw lastError ?? new ApiClientError('Request failed');
};

// Build full URL for MCP endpoints via gateway
const buildMcpUrl = (endpoint: string): string => {
  const baseUrl = apiConfig.baseUrl || window.location.origin;
  return `${baseUrl}${endpoint}`;
};

/**
 * Fetch billing data from the MCP gateway
 */
export const fetchBillingData = async (accessToken: string, days: number = 30): Promise<BillingData> => {
  const url = buildMcpUrl(API_ENDPOINTS.BILLING);
  const data = await fetchWithRetry<BillingData>(
    url,
    {
      method: 'POST',
      body: JSON.stringify({ days }),
    },
    accessToken
  );
  return data;
};

/**
 * Fetch pricing and optimization data from the MCP gateway
 */
export const fetchPricingData = async (accessToken: string, lookbackDays: number = 30): Promise<PricingData> => {
  const url = buildMcpUrl(API_ENDPOINTS.PRICING);
  const data = await fetchWithRetry<PricingData>(
    url,
    {
      method: 'POST',
      body: JSON.stringify({ lookback_days: lookbackDays }),
    },
    accessToken
  );
  return data;
};

/**
 * Search the knowledge base
 */
export const searchKnowledgeBase = async (
  accessToken: string,
  request: KbSearchRequest
): Promise<KbResponse> => {
  const url = buildMcpUrl(API_ENDPOINTS.KNOWLEDGE_BASE);
  const data = await fetchWithRetry<KbResponse>(
    url,
    {
      method: 'POST',
      body: JSON.stringify({ action: 'search', ...request }),
    },
    accessToken
  );
  return data;
};

/**
 * Trigger knowledge base ingestion
 */
export const ingestKnowledgeBase = async (
  accessToken: string,
  request?: KbIngestRequest
): Promise<KbResponse> => {
  const url = buildMcpUrl(API_ENDPOINTS.KNOWLEDGE_BASE);
  const data = await fetchWithRetry<KbResponse>(
    url,
    {
      method: 'POST',
      body: JSON.stringify({ action: 'ingest', ...request }),
    },
    accessToken
  );
  return data;
};

/**
 * Get a comprehensive workflow report combining billing, pricing, and KB insights
 */
export const fetchWorkflowReport = async (
  accessToken: string,
  lookbackDays: number = 30,
  searchQuery?: string
): Promise<WorkflowReportData> => {
  const url = buildMcpUrl(API_ENDPOINTS.WORKFLOW);
  const data = await fetchWithRetry<WorkflowReportData>(
    url,
    {
      method: 'POST',
      body: JSON.stringify({ lookback_days: lookbackDays, search_query: searchQuery }),
    },
    accessToken
  );
  return data;
};

/**
 * Invoke the Agent Runtime directly using AWS SigV4 signing
 * This requires the AWS SDK to be loaded in the browser
 */
export const invokeAgentRuntime = async (
  accessToken: string,
  prompt: string
): Promise<{ status: string; response: string; environment: string }> => {
  // For now, use the workflow endpoint as a proxy
  // In production, this would use AWS SDK with SigV4 signing
  return fetchWorkflowReport(accessToken, 30, prompt).then(report => ({
    status: report.status,
    response: report.summary,
    environment: 'production',
  }));
};
