/**
 * @jest-environment jsdom
 */

import { render, screen, waitFor } from '@testing-library/react';
import { MetricCard } from '../components/MetricCard';
import type { Metric } from '../types';

describe('MetricCard', () => {
  const mockMetric: Metric = {
    id: 'spend',
    label: 'Monthly Cloud Spend',
    value: '$84,532.00',
    delta: '5.2% vs last month',
    direction: 'down',
    progress: 78,
  };

  it('renders metric label and value correctly', () => {
    render(<MetricCard metric={mockMetric} />);
    
    expect(screen.getByText('Monthly Cloud Spend')).toBeInTheDocument();
    expect(screen.getByText('$84,532.00')).toBeInTheDocument();
  });

  it('displays delta with correct direction indicator for "down"', () => {
    render(<MetricCard metric={mockMetric} />);
    
    const deltaElement = screen.getByText(/5\.2% vs last month/i);
    expect(deltaElement).toBeInTheDocument();
    expect(deltaElement).toHaveTextContent('▼ 5.2% vs last month');
  });

  it('displays delta with correct direction indicator for "up"', () => {
    const upMetric: Metric = {
      ...mockMetric,
      direction: 'up',
    };
    
    render(<MetricCard metric={upMetric} />);
    
    const deltaElement = screen.getByText(/5\.2% vs last month/i);
    expect(deltaElement).toHaveTextContent('▲ 5.2% vs last month');
  });

  it('applies positive class for upward direction', () => {
    const upMetric: Metric = {
      ...mockMetric,
      direction: 'up',
    };
    
    render(<MetricCard metric={upMetric} />);
    
    const deltaElement = screen.getByText(/5\.2% vs last month/i);
    expect(deltaElement).toHaveClass('positive');
  });

  it('applies negative class for downward direction', () => {
    render(<MetricCard metric={mockMetric} />);
    
    const deltaElement = screen.getByText(/5\.2% vs last month/i);
    expect(deltaElement).toHaveClass('negative');
  });

  it('renders progress bar with correct width', () => {
    render(<MetricCard metric={mockMetric} />);
    
    const progressBar = screen.getByRole('progressbar');
    expect(progressBar).toHaveAttribute('aria-valuenow', '78');
    expect(progressBar).toHaveAttribute('aria-valuemin', '0');
    expect(progressBar).toHaveAttribute('aria-valuemax', '100');
    
    const progressFill = progressBar.querySelector('.progress-fill');
    expect(progressFill).toHaveStyle('width: 78%');
  });

  it('has proper accessibility attributes', () => {
    render(<MetricCard metric={mockMetric} />);
    
    const article = screen.getByLabelText('Monthly Cloud Spend');
    expect(article).toHaveTagName('article');
    
    const progressbar = screen.getByRole('progressbar');
    expect(progressbar).toBeInTheDocument();
  });

  it('handles different metric types correctly', () => {
    const percentageMetric: Metric = {
      id: 'efficiency',
      label: 'Compute Efficiency',
      value: '72%',
      delta: '3 pts improved',
      direction: 'up',
      progress: 72,
    };
    
    render(<MetricCard metric={percentageMetric} />);
    
    expect(screen.getByText('Compute Efficiency')).toBeInTheDocument();
    expect(screen.getByText('72%')).toBeInTheDocument();
    expect(screen.getByText('3 pts improved')).toBeInTheDocument();
  });
});
