import type { BillingData, PricingData, WorkflowReportData } from '../types';

export const mockBillingData: BillingData = {
  status: 'Mock mode active',
  summary: 'Mock billing data generated locally.',
  cost_and_usage: {
    ResultsByTime: [
      { TimePeriod: { Start: '2026-04-01', End: '2026-04-02' }, Total: { UnblendedCost: { Amount: '120.50', Unit: 'USD' } } },
      { TimePeriod: { Start: '2026-04-02', End: '2026-04-03' }, Total: { UnblendedCost: { Amount: '115.20', Unit: 'USD' } } },
      { TimePeriod: { Start: '2026-04-03', End: '2026-04-04' }, Total: { UnblendedCost: { Amount: '135.80', Unit: 'USD' } } },
      { TimePeriod: { Start: '2026-04-04', End: '2026-04-05' }, Total: { UnblendedCost: { Amount: '142.10', Unit: 'USD' } } },
      { TimePeriod: { Start: '2026-04-05', End: '2026-04-06' }, Total: { UnblendedCost: { Amount: '110.00', Unit: 'USD' } } },
      { TimePeriod: { Start: '2026-04-06', End: '2026-04-07' }, Total: { UnblendedCost: { Amount: '125.75', Unit: 'USD' } } },
      { TimePeriod: { Start: '2026-04-07', End: '2026-04-08' }, Total: { UnblendedCost: { Amount: '150.25', Unit: 'USD' } } },
    ]
  },
  budget: {
    BudgetName: 'FinOps-Monthly-Budget',
    BudgetLimit: { Amount: 4000, Unit: 'USD' },
    CalculatedSpend: {
      ActualSpend: { Amount: 2850.50, Unit: 'USD' },
      ForecastedSpend: { Amount: 4100.00, Unit: 'USD' }
    },
    Status: 'OK'
  }
};

export const mockPricingData: PricingData = {
  status: 'Mock mode active',
  summary: 'Mock pricing and optimization data generated locally.',
  service_costs: {
    ResultsByTime: [
      {
        Groups: [
          { Keys: ['Amazon Elastic Compute Cloud - Compute'], Metrics: { UnblendedCost: { Amount: '1500.25', Unit: 'USD' } } },
          { Keys: ['Amazon Relational Database Service'], Metrics: { UnblendedCost: { Amount: '800.50', Unit: 'USD' } } },
          { Keys: ['Amazon Simple Storage Service'], Metrics: { UnblendedCost: { Amount: '250.75', Unit: 'USD' } } },
          { Keys: ['AWS Lambda'], Metrics: { UnblendedCost: { Amount: '120.00', Unit: 'USD' } } },
          { Keys: ['Amazon DynamoDB'], Metrics: { UnblendedCost: { Amount: '179.00', Unit: 'USD' } } },
        ]
      }
    ]
  },
  compute_optimizer: {
    instanceRecommendations: [
      {
        instanceArn: 'arn:aws:ec2:us-east-1:123456789012:instance/i-0abcdef1234567890',
        currentInstanceType: 'm5.xlarge',
        recommendationOptionScores: [
          { instanceType: 't3.xlarge', score: 95 },
          { instanceType: 'm5.large', score: 85 }
        ],
        findingReasonCodes: ['Overprovisioned']
      },
      {
        instanceArn: 'arn:aws:ec2:us-east-1:123456789012:instance/i-0987654321fedcba0',
        currentInstanceType: 'c5.2xlarge',
        recommendationOptionScores: [
          { instanceType: 'c5.xlarge', score: 90 }
        ],
        findingReasonCodes: ['Overprovisioned']
      }
    ]
  }
};

export const mockWorkflowReport: WorkflowReportData = {
  status: 'Mock mode active',
  summary: JSON.stringify({
    summary: "Based on the simulated AWS data, your current run rate is within the budget limits but your forecasted spend ($4,100) exceeds the $4,000 monthly budget. There are immediate savings opportunities available in EC2.",
    metrics: [
      { id: "actual", label: "Actual Spend", value: "$2,850.50", direction: "up", delta: "+15%", progress: 71 },
      { id: "forecast", label: "Forecast Spend", value: "$4,100.00", direction: "down", delta: "Over budget", progress: 102 }
    ],
    insights: [
      { severity: "high", title: "Budget Warning", detail: "Forecasted spend exceeds budget by $100." },
      { severity: "medium", title: "EC2 Optimization", detail: "Downsize m5.xlarge to t3.xlarge to save an estimated $45/month." },
      { severity: "low", title: "S3 Storage", detail: "Consider migrating older backups to S3 Glacier." }
    ]
  }),
  billing: mockBillingData,
  pricing: mockPricingData,
  knowledge_base: {
    status: 'success',
    operation: 'search',
    result_count: 1,
    results: [
      { score: 0.95, content: 'Mock knowledge base insight regarding tagging strategies.' }
    ]
  }
};
