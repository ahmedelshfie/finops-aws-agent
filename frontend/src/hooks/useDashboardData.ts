/**
 * Custom hook for fetching dashboard data from the backend.
 * Handles loading states, error handling, and data transformation.
 */

import { useCallback, useEffect, useState } from 'react';
import type { DashboardData, Metric, Insight, BillingData, PricingData } from '../types';
import { fetchBillingData, fetchPricingData } from '@apiClient';

interface UseDashboardDataOptions {
  autoFetch?: boolean;
  lookbackDays?: number;
}

interface UseDashboardDataReturn {
  data: DashboardData | null;
  isLoading: boolean;
  error: string | null;
  hasLoadedOnce: boolean;
  refetch: () => Promise<void>;
}

// Transform billing API response into dashboard metrics
const transformBillingToMetrics = (billing: BillingData): Partial<Metric>[] => {
  const metrics: Partial<Metric>[] = [];
  
  if (billing.cost_and_usage?.ResultsByTime?.[0]) {
    const costData = billing.cost_and_usage.ResultsByTime[0];
    const amount = parseFloat(costData.Total?.UnblendedCost?.Amount ?? '0');
    
    metrics.push({
      id: 'spend',
      label: 'Monthly Cloud Spend',
      value: `$${amount.toLocaleString(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`,
      delta: 'vs last period',
      direction: 'down', // Lower spend is better
      progress: Math.min(100, Math.max(0, (amount / 100000) * 100)),
    });
  }
  
  if (billing.budget) {
    const budget = billing.budget;
    const actualSpend = budget.CalculatedSpend?.ActualSpend?.Amount ?? 0;
    const budgetLimit = budget.BudgetLimit?.Amount ?? 0;
    
    if (budgetLimit > 0) {
      const utilization = (actualSpend / budgetLimit) * 100;
      
      metrics.push({
        id: 'budget-utilization',
        label: 'Budget Utilization',
        value: `${utilization.toFixed(1)}%`,
        delta: `of ${budget.BudgetLimit?.Unit ?? 'USD'} ${budgetLimit.toLocaleString()}`,
        direction: utilization > 90 ? 'down' : 'up',
        progress: Math.min(100, utilization),
      });
    }
  }
  
  return metrics;
};

// Transform pricing API response into dashboard metrics and insights
const transformPricingToMetrics = (pricing: PricingData): { metrics: Partial<Metric>[]; insights: Insight[] } => {
  const metrics: Partial<Metric>[] = [];
  const insights: Insight[] = [];
  
  // Extract service costs
  if (pricing.service_costs?.ResultsByTime?.[0]?.Groups) {
    const groups = pricing.service_costs.ResultsByTime[0].Groups;
    const totalCost = groups.reduce((sum, group) => {
      return sum + parseFloat(group.Metrics?.UnblendedCost?.Amount ?? '0');
    }, 0);
    
    // Find top services
    const sortedServices = [...groups]
      .sort((a, b) => {
        const aCost = parseFloat(a.Metrics?.UnblendedCost?.Amount ?? '0');
        const bCost = parseFloat(b.Metrics?.UnblendedCost?.Amount ?? '0');
        return bCost - aCost;
      })
      .slice(0, 3);
    
    if (sortedServices.length > 0) {
      const topService = sortedServices[0];
      const topServiceName = topService.Keys?.[0] ?? 'Unknown';
      const topServiceCost = parseFloat(topService.Metrics?.UnblendedCost?.Amount ?? '0');
      const percentage = totalCost > 0 ? (topServiceCost / totalCost) * 100 : 0;
      
      insights.push({
        title: 'Top spending service',
        detail: `${topServiceName} accounts for ${percentage.toFixed(1)}% of total costs (${topServiceCost.toFixed(2)} USD)`,
        severity: 'medium',
      });
    }
  }
  
  // Extract Compute Optimizer recommendations
  const recommendations = pricing.compute_optimizer && 'instanceRecommendations' in pricing.compute_optimizer
    ? pricing.compute_optimizer.instanceRecommendations ?? []
    : [];
  
  if (recommendations.length > 0) {
    const rightsizingOpportunities = recommendations.filter(r => 
      r.findingReasonCodes?.some(code => code.includes('RIGHT_SIZING'))
    ).length;
    
    if (rightsizingOpportunities > 0) {
      insights.push({
        title: 'Right-sizing opportunities',
        detail: `${rightsizingOpportunities} EC2 instances could be optimized for better cost efficiency`,
        severity: rightsizingOpportunities > 5 ? 'high' : 'medium',
      });
    }
    
    metrics.push({
      id: 'optimization-score',
      label: 'Optimization Opportunities',
      value: recommendations.length.toString(),
      delta: 'instances analyzed',
      direction: 'up',
      progress: Math.min(100, recommendations.length * 10),
    });
  }
  
  return { metrics, insights };
};

// Generate insights from combined data
const generateInsights = (billing?: BillingData, pricing?: PricingData): Insight[] => {
  const insights: Insight[] = [];
  
  // Budget insights
  if (billing?.budget) {
    const actualSpend = billing.budget.CalculatedSpend?.ActualSpend?.Amount ?? 0;
    const budgetLimit = billing.budget.BudgetLimit?.Amount ?? 0;
    
    if (budgetLimit > 0 && actualSpend > budgetLimit * 0.8) {
      const percentage = (actualSpend / budgetLimit) * 100;
      insights.push({
        title: 'Budget alert',
        detail: `You've used ${percentage.toFixed(1)}% of your monthly budget`,
        severity: percentage > 100 ? 'high' : 'medium',
      });
    }
  }
  
  // Add pricing insights
  const { insights: pricingInsights } = transformPricingToMetrics(pricing ?? {} as PricingData);
  insights.push(...pricingInsights);
  
  // Default insight if no issues found
  if (insights.length === 0) {
    insights.push({
      title: 'All systems normal',
      detail: 'No significant cost anomalies or optimization opportunities detected',
      severity: 'low',
    });
  }
  
  return insights.slice(0, 5); // Limit to 5 insights
};

export const useDashboardData = (
  getAccessToken: () => string | undefined,
  options: UseDashboardDataOptions = {}
): UseDashboardDataReturn => {
  const { autoFetch = true, lookbackDays = 30 } = options;
  
  const [data, setData] = useState<DashboardData | null>(null);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [hasLoadedOnce, setHasLoadedOnce] = useState(false);
  
  const fetchData = useCallback(async () => {
    const token = getAccessToken();
    if (!token) {
      setError('Authentication required');
      return;
    }
    
    setIsLoading(true);
    setError(null);
    
    try {
      const [billing, pricing] = await Promise.all([
        fetchBillingData(token, lookbackDays).catch(err => {
          console.warn('Failed to fetch billing data:', err);
          return null;
        }),
        fetchPricingData(token, lookbackDays).catch(err => {
          console.warn('Failed to fetch pricing data:', err);
          return null;
        }),
      ]);
      
      // Transform API responses into dashboard data
      const billingMetrics = billing ? transformBillingToMetrics(billing) : [];
      const pricingResult = pricing 
        ? transformPricingToMetrics(pricing) 
        : { metrics: [], insights: [] };
      const pricingMetrics = pricingResult.metrics;
      
      const allMetrics: Metric[] = [
        ...billingMetrics,
        ...pricingMetrics,
      ].filter((m): m is Metric => m.id !== undefined && m.value !== undefined);
      
      // Ensure we always have some metrics to display
      const defaultMetrics: Metric[] = [
        {
          id: 'status',
          label: 'System Status',
          value: 'Operational',
          delta: 'All services running',
          direction: 'up',
          progress: 100,
        },
      ];
      
      const metrics = allMetrics.length > 0 ? allMetrics : defaultMetrics;
      const insights = generateInsights(billing ?? undefined, pricing ?? undefined);
      
      setData({
        metrics,
        insights,
        lastUpdated: new Date().toISOString(),
        billing: billing ?? undefined,
        pricing: pricing ?? undefined,
      });
      
      setHasLoadedOnce(true);
    } catch (err) {
      const message = err instanceof Error ? err.message : 'Failed to load dashboard data';
      setError(message);
      console.error('Dashboard data fetch error:', err);
    } finally {
      setIsLoading(false);
    }
  }, [getAccessToken, lookbackDays]);
  
  useEffect(() => {
    if (autoFetch) {
      fetchData();
    }
  }, [autoFetch, fetchData]);
  
  return {
    data,
    isLoading,
    error,
    hasLoadedOnce,
    refetch: fetchData,
  };
};
