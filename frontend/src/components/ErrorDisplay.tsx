/**
 * Error display component for API and loading errors.
 */

import React from 'react';

interface ErrorDisplayProps {
  message: string;
  onRetry?: () => void;
  title?: string;
}

export const ErrorDisplay: React.FC<ErrorDisplayProps> = ({ 
  message, 
  onRetry,
  title = 'Something went wrong'
}) => {
  return (
    <div className="error-display" role="alert">
      <div className="error-icon" aria-hidden="true">⚠️</div>
      <h3 className="error-title">{title}</h3>
      <p className="error-message">{message}</p>
      {onRetry && (
        <button 
          className="retry-button" 
          onClick={onRetry}
          type="button"
        >
          Try Again
        </button>
      )}
    </div>
  );
};

/**
 * Empty state component for when there's no data to display.
 */
interface EmptyStateProps {
  message?: string;
  action?: React.ReactNode;
}

export const EmptyState: React.FC<EmptyStateProps> = ({ 
  message = 'No data available',
  action 
}) => {
  return (
    <div className="empty-state">
      <div className="empty-icon" aria-hidden="true">📊</div>
      <p className="empty-message">{message}</p>
      {action && <div className="empty-action">{action}</div>}
    </div>
  );
};
