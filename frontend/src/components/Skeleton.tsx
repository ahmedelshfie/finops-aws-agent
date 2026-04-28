/**
 * Loading skeleton component for dashboard metrics.
 */

import React from 'react';

export const MetricsSkeleton: React.FC = () => {
  return (
    <section className="metrics-grid" aria-label="Loading metrics...">
      {[1, 2, 3, 4].map((i) => (
        <article key={i} className="metric-card metric-card--loading">
          <div className="skeleton skeleton-text skeleton-label" />
          <div className="skeleton skeleton-value" />
          <div className="skeleton skeleton-delta" />
          <div className="skeleton skeleton-progress" />
        </article>
      ))}
    </section>
  );
};

/**
 * Loading skeleton for insights panel.
 */
export const InsightsSkeleton: React.FC = () => {
  return (
    <ul className="insights-list">
      {[1, 2, 3].map((i) => (
        <li key={i} className="insight-item insight-item--loading">
          <div className="skeleton skeleton-badge" />
          <div className="insight-content">
            <div className="skeleton skeleton-text skeleton-title" />
            <div className="skeleton skeleton-text skeleton-detail" />
          </div>
        </li>
      ))}
    </ul>
  );
};

/**
 * Full dashboard loading state.
 */
export const DashboardLoading: React.FC = () => {
  return (
    <div className="dashboard-loading">
      <MetricsSkeleton />
      <section className="dashboard-panels">
        <article className="panel analytics-panel">
          <div className="panel-heading">
            <div className="skeleton skeleton-text" style={{ width: '150px' }} />
          </div>
          <div className="skeleton skeleton-chart" />
        </article>
        <article className="panel insights-panel">
          <div className="panel-heading">
            <div className="skeleton skeleton-text" style={{ width: '120px' }} />
          </div>
          <InsightsSkeleton />
        </article>
      </section>
    </div>
  );
};
