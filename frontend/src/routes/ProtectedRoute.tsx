import React from "react";
import { useAuth } from "../auth/AuthProvider";

export const ProtectedRoute: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { isAuthenticated, loading, login, error } = useAuth();

  if (loading) {
    return <p>Loading session...</p>;
  }

  if (!isAuthenticated) {
    return (
      <div>
        <p>{error ?? "Please sign in to continue."}</p>
        <button onClick={() => void login()}>Sign in</button>
      </div>
    );
  }

  return <>{children}</>;
};
