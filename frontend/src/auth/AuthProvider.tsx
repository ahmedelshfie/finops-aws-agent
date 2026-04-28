import React, { createContext, useContext, useEffect, useMemo, useState } from "react";
import { handleSignInCallback, loadTokens, refreshSession, signInWithRedirect, signOut } from "@cognitoAuth";

type AuthState = {
  isAuthenticated: boolean;
  loading: boolean;
  error?: string;
  accessToken?: string;
};

type AuthContextType = AuthState & {
  login: () => Promise<void>;
  logout: () => void;
  refresh: () => Promise<void>;
};

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [state, setState] = useState<AuthState>({ isAuthenticated: false, loading: true });

  const refresh = async (): Promise<void> => {
    try {
      const tokens = await refreshSession();
      setState({
        isAuthenticated: Boolean(tokens?.accessToken),
        loading: false,
        accessToken: tokens?.accessToken,
      });
    } catch (error) {
      setState({ isAuthenticated: false, loading: false, error: error instanceof Error ? error.message : "Authentication failed." });
    }
  };

  useEffect(() => {
    (async () => {
      try {
        await handleSignInCallback();
        const existing = loadTokens();
        if (existing) {
          setState({ isAuthenticated: true, loading: false, accessToken: existing.accessToken });
          return;
        }
      } catch (error) {
        setState({ isAuthenticated: false, loading: false, error: error instanceof Error ? error.message : "Authentication failed." });
        return;
      }

      await refresh();
    })();
  }, []);

  const value = useMemo<AuthContextType>(
    () => ({
      ...state,
      login: signInWithRedirect,
      logout: signOut,
      refresh,
    }),
    [state],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
};

export const useAuth = (): AuthContextType => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error("useAuth must be used within AuthProvider");
  }
  return context;
};
