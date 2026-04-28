type TokenSet = {
  accessToken: string;
  idToken: string;
  refreshToken?: string;
  expiresAt: number;
  tokenType: string;
};

const STORAGE_KEY = "finops.auth.tokens";

export const loadTokens = (): TokenSet | null => {
  const raw = localStorage.getItem(STORAGE_KEY);
  if (!raw) return null;
  try {
    return JSON.parse(raw) as TokenSet;
  } catch {
    return null;
  }
};

const saveTokens = (tokens: TokenSet): void => {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(tokens));
};

export const clearTokens = (): void => {
  localStorage.removeItem(STORAGE_KEY);
};

export const signInWithRedirect = async (): Promise<void> => {
  saveTokens({
    accessToken: "mock-access-token",
    idToken: "mock-id-token",
    refreshToken: "mock-refresh-token",
    expiresAt: Date.now() + 3600 * 1000,
    tokenType: "Bearer"
  });
  window.location.assign("/");
};

export const handleSignInCallback = async (): Promise<void> => {
  // No-op in mock mode
};

export const refreshSession = async (): Promise<TokenSet | null> => {
  const tokens = loadTokens();
  if (tokens) {
    tokens.expiresAt = Date.now() + 3600 * 1000;
    saveTokens(tokens);
    return tokens;
  }
  return null;
};

export const signOut = (): void => {
  clearTokens();
  window.location.assign("/");
};
