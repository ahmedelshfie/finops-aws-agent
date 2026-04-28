/**
 * Reusable Insight Card component for displaying dashboard insights.
 */

import React from 'react';
import type { Insight } from '../types';

interface InsightCardProps {
  insight: Insight;
}

export const InsightCard: React.FC<InsightCardProps> = ({ insight }) => {
  return (
    <li className="insight-item">
      <span className={`severity-badge severity-${insight.severity}`}>
        {insight.severity}
      </span>
      <div className="insight-content">
        <strong className="insight-title">{insight.title}</strong>
        <p className="insight-detail">{insight.detail}</p>
      </div>
    </li>
  );
};
