/**
 * Reusable Metric Card component for displaying dashboard metrics.
 */

import React from 'react';
import type { Metric } from '../types';

interface MetricCardProps {
  metric: Metric;
}

export const MetricCard: React.FC<MetricCardProps> = ({ metric }) => {
  return (
    <article className="metric-card" aria-label={metric.label}>
      <p className="metric-label">{metric.label}</p>
      <h2 className="metric-value">{metric.value}</h2>
      <span className={`metric-delta ${metric.direction === 'up' ? 'positive' : 'negative'}`}>
        {metric.direction === 'up' ? '▲' : '▼'} {metric.delta}
      </span>
      <div className="progress-track" role="progressbar" aria-valuenow={metric.progress} aria-valuemin={0} aria-valuemax={100}>
        <div 
          className="progress-fill" 
          style={{ width: `${metric.progress}%` }}
          aria-hidden="true"
        />
      </div>
    </article>
  );
};
