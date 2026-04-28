/**
 * @jest-environment jsdom
 */

import { renderHook, waitFor } from '@testing-library/react';
import { useDashboardData } from '../hooks/useDashboardData';

// Mock the API client
jest.mock('../services/apiClient', () => ({
  fetchBillingData: jest.fn(),
  fetchPricingData: jest.fn(),
}));

const { fetchBillingData, fetchPricingData } = jest.requireMock('../services/apiClient');

describe('useDashboardData', () => {
  const mockGetAccessToken = jest.fn(() => 'mock-access-token');

  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('starts with loading state', () => {
    const { result } = renderHook(() => useDashboardData(mockGetAccessToken, { autoFetch: false }));
    
    expect(result.current.isLoading).toBe(false);
    expect(result.current.data).toBeNull();
    expect(result.current.error).toBeNull();
  });

  it('fetches data on mount when autoFetch is true', async () => {
    fetchBillingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test billing summary',
      cost_and_usage: {
        ResultsByTime: [{
          Total: {
            UnblendedCost: { Amount: '50000', Unit: 'USD' }
          }
        }]
      },
      budget: null
    });

    fetchPricingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test pricing summary',
      service_costs: {
        ResultsByTime: [{
          Groups: [
            { Keys: ['Amazon EC2'], Metrics: { UnblendedCost: { Amount: '30000', Unit: 'USD' } } },
            { Keys: ['Amazon S3'], Metrics: { UnblendedCost: { Amount: '5000', Unit: 'USD' } } }
          ]
        }]
      },
      compute_optimizer: {}
    });

    const { result } = renderHook(() => useDashboardData(mockGetAccessToken, { autoFetch: true }));
    
    // Initial state
    expect(result.current.isLoading).toBe(true);
    
    // Wait for data to be fetched
    await waitFor(() => {
      expect(result.current.isLoading).toBe(false);
    });
    
    expect(result.current.data).not.toBeNull();
    expect(result.current.hasLoadedOnce).toBe(true);
  });

  it('handles API errors gracefully', async () => {
    fetchBillingData.mockRejectedValue(new Error('Network error'));
    fetchPricingData.mockRejectedValue(new Error('Network error'));

    const { result } = renderHook(() => useDashboardData(mockGetAccessToken, { autoFetch: true }));
    
    await waitFor(() => {
      expect(result.current.isLoading).toBe(false);
    });
    
    // Should still have default metrics even on error
    expect(result.current.data?.metrics).toBeDefined();
  });

  it('transforms billing data into metrics correctly', async () => {
    fetchBillingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      cost_and_usage: {
        ResultsByTime: [{
          Total: {
            UnblendedCost: { Amount: '75000.50', Unit: 'USD' }
          }
        }]
      },
      budget: {
        BudgetName: 'Test Budget',
        BudgetLimit: { Amount: 100000, Unit: 'USD' },
        CalculatedSpend: {
          ActualSpend: { Amount: 75000, Unit: 'USD' }
        }
      }
    });

    fetchPricingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      service_costs: { ResultsByTime: [{ Groups: [] }] },
      compute_optimizer: {}
    });

    const { result } = renderHook(() => useDashboardData(mockGetAccessToken, { autoFetch: true }));
    
    await waitFor(() => {
      expect(result.current.isLoading).toBe(false);
    });
    
    const spendMetric = result.current.data?.metrics.find(m => m.id === 'spend');
    expect(spendMetric).toBeDefined();
    expect(spendMetric?.value).toContain('$75,000.50');
    
    const budgetMetric = result.current.data?.metrics.find(m => m.id === 'budget-utilization');
    expect(budgetMetric).toBeDefined();
    expect(budgetMetric?.value).toBe('75.0%');
  });

  it('generates insights from pricing data', async () => {
    fetchBillingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      cost_and_usage: { ResultsByTime: [{ Total: { UnblendedCost: { Amount: '10000', Unit: 'USD' } } }] },
      budget: null
    });

    fetchPricingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      service_costs: {
        ResultsByTime: [{
          Groups: [
            { Keys: ['Amazon EC2'], Metrics: { UnblendedCost: { Amount: '8000', Unit: 'USD' } } },
            { Keys: ['Amazon RDS'], Metrics: { UnblendedCost: { Amount: '2000', Unit: 'USD' } } }
          ]
        }]
      },
      compute_optimizer: {
        instanceRecommendations: [
          { findingReasonCodes: ['RIGHT_SIZING'] },
          { findingReasonCodes: ['RIGHT_SIZING'] }
        ]
      }
    });

    const { result } = renderHook(() => useDashboardData(mockGetAccessToken, { autoFetch: true }));
    
    await waitFor(() => {
      expect(result.current.isLoading).toBe(false);
    });
    
    expect(result.current.data?.insights.length).toBeGreaterThan(0);
  });

  it('provides refetch function', async () => {
    fetchBillingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      cost_and_usage: { ResultsByTime: [{ Total: { UnblendedCost: { Amount: '1000', Unit: 'USD' } } }] },
      budget: null
    });
    fetchPricingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      service_costs: { ResultsByTime: [{ Groups: [] }] },
      compute_optimizer: {}
    });

    const { result } = renderHook(() => useDashboardData(mockGetAccessToken, { autoFetch: true }));
    
    await waitFor(() => {
      expect(result.current.isLoading).toBe(false);
    });
    
    expect(typeof result.current.refetch).toBe('function');
  });

  it('respects lookbackDays parameter', async () => {
    fetchBillingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      cost_and_usage: { ResultsByTime: [{ Total: { UnblendedCost: { Amount: '1000', Unit: 'USD' } } }] },
      budget: null
    });
    fetchPricingData.mockResolvedValue({
      status: 'ok',
      summary: 'Test',
      service_costs: { ResultsByTime: [{ Groups: [] }] },
      compute_optimizer: {}
    });

    renderHook(() => useDashboardData(mockGetAccessToken, { lookbackDays: 90 }));
    
    await waitFor(() => {
      expect(fetchBillingData).toHaveBeenCalledWith('mock-access-token', 90);
      expect(fetchPricingData).toHaveBeenCalledWith('mock-access-token', 90);
    });
  });

  it('handles missing authentication token', async () => {
    const noTokenGetter = jest.fn(() => undefined);
    
    const { result } = renderHook(() => useDashboardData(noTokenGetter, { autoFetch: true }));
    
    await waitFor(() => {
      expect(result.current.isLoading).toBe(false);
    });
    
    expect(result.current.error).toBe('Authentication required');
  });
});
