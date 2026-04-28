/**
 * Core type definitions for the FinOps application.
 */

// API Response types
export interface ApiResponse<T> {
  status: 'ok' | 'error';
  data?: T;
  message?: string;
  detail?: string;
}

export interface ApiError {
  status: number;
  message: string;
  detail?: string;
}

// Billing types
export interface CostData {
  amount: number;
  unit: string;
  startDate: string;
  endDate: string;
}

export interface BudgetInfo {
  BudgetName: string;
  BudgetLimit?: {
    Amount?: number;
    Unit?: string;
  };
  CalculatedSpend?: {
    ActualSpend?: {
      Amount?: number;
      Unit?: string;
    };
    ForecastedSpend?: {
      Amount?: number;
      Unit?: string;
    };
  };
  Status?: string;
}

export interface BillingData {
  status: string;
  summary: string;
  cost_and_usage?: {
    ResultsByTime?: Array<{
      TimePeriod?: {
        Start?: string;
        End?: string;
      };
      Total?: {
        UnblendedCost?: {
          Amount?: string;
          Unit?: string;
        };
      };
    }>;
  };
  budget?: BudgetInfo | null;
}

// Pricing types
export interface ServiceCost {
  serviceName: string;
  cost: number;
  unit: string;
}

export interface ComputeOptimizerRecommendation {
  instanceArn?: string;
  currentInstanceType?: string;
  recommendationOptionScores?: Array<{
    instanceType?: string;
    score?: number;
  }>;
  findingReasonCodes?: string[];
}

export interface PricingData {
  status: string;
  summary: string;
  service_costs?: {
    ResultsByTime?: Array<{
      Groups?: Array<{
        Keys?: string[];
        Metrics?: {
          UnblendedCost?: {
            Amount?: string;
            Unit?: string;
          };
        };
      }>;
    }>;
  };
  compute_optimizer?: {
    instanceRecommendations?: ComputeOptimizerRecommendation[];
  } | { error?: string };
}

// Knowledge Base types
export interface KbSearchResult {
  score?: number;
  content: string;
  metadata?: Record<string, unknown>;
  location?: {
    s3Location?: {
      uri?: string;
    };
    type?: string;
  };
}

export interface KbIngestJob {
  ingestionJobId?: string;
  status?: string;
  startedAt?: string;
}

export interface KbSearchRequest {
  query: string;
  maxResults?: number;
  filters?: Record<string, string | string[]>;
}

export interface KbIngestRequest {
  clientToken?: string;
  description?: string;
}

export interface KbSearchResponse {
  status: string;
  operation: 'search';
  result_count: number;
  results: KbSearchResult[];
}

export interface KbIngestResponse {
  status: string;
  operation: 'ingest';
  ingestion_job: KbIngestJob;
}

export type KbResponse = KbSearchResponse | KbIngestResponse;

// Workflow types
export interface WorkflowReportRequest {
  lookback_days?: number;
  search_query?: string;
}

export interface WorkflowReportData {
  status: string;
  summary: string;
  billing?: BillingData;
  pricing?: PricingData;
  knowledge_base?: KbSearchResponse;
}

// Dashboard/Metrics types
export interface Metric {
  id: string;
  label: string;
  value: string;
  delta: string;
  direction: 'up' | 'down';
  progress: number;
}

export interface Insight {
  title: string;
  detail: string;
  severity: 'high' | 'medium' | 'low';
}

export interface DashboardData {
  metrics: Metric[];
  insights: Insight[];
  lastUpdated: string;
  billing?: BillingData;
  pricing?: PricingData;
}

// Loading and UI state types
export interface LoadingState {
  isLoading: boolean;
  error?: string;
  hasLoadedOnce: boolean;
}

export type Severity = 'high' | 'medium' | 'low' | 'info';
