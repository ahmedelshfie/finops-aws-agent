import type { BillingData, PricingData, KbResponse, KbSearchRequest, KbIngestRequest, WorkflowReportData } from '../types';
import { mockBillingData, mockPricingData, mockWorkflowReport } from './mockData';

const delay = (ms: number): Promise<void> => new Promise(resolve => setTimeout(resolve, ms));

export class ApiClientError extends Error {
  constructor(message: string, public status?: number, public detail?: string) {
    super(message);
    this.name = 'ApiClientError';
  }
}

export const fetchBillingData = async (accessToken: string, days: number = 30): Promise<BillingData> => {
  await delay(800);
  return mockBillingData;
};

export const fetchPricingData = async (accessToken: string, lookbackDays: number = 30): Promise<PricingData> => {
  await delay(800);
  return mockPricingData;
};

export const searchKnowledgeBase = async (accessToken: string, request: KbSearchRequest): Promise<KbResponse> => {
  await delay(800);
  return mockWorkflowReport.knowledge_base!;
};

export const ingestKnowledgeBase = async (accessToken: string, request?: KbIngestRequest): Promise<KbResponse> => {
  await delay(800);
  return { status: 'success', operation: 'ingest', ingestion_job: { ingestionJobId: 'mock-123', status: 'IN_PROGRESS' } };
};

export const fetchWorkflowReport = async (accessToken: string, lookbackDays: number = 30, searchQuery?: string): Promise<WorkflowReportData> => {
  await delay(800);
  return mockWorkflowReport;
};

export const invokeAgentRuntime = async (accessToken: string, prompt: string): Promise<{ status: string; response: string; environment: string }> => {
  await delay(1200);
  return {
    status: 'success',
    response: `This is a mock response from the agent for the prompt: "${prompt}".`,
    environment: 'mock'
  };
};
