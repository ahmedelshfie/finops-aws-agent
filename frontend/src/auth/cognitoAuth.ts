import { cognitoConfig } from "../config/env";

type TokenSet = {
  accessToken: string;
  idToken: string;
  refreshToken?: string;
  expiresAt: number;
  tokenType: string;
};

const STORAGE_KEY = "finops.auth.tokens";
const VERIFIER_KEY = "finops.auth.pkce.verifier";

const randomString = (bytes = 32): string => {
  const array = new Uint8Array(bytes);
  crypto.getRandomValues(array);
  return btoa(String.fromCharCode(...array)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

const sha256 = async (plain: string): Promise<string> => {
  const data = new TextEncoder().encode(plain);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return btoa(String.fromCharCode(...new Uint8Array(digest))).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

export const loadTokens = (): TokenSet | null => {
  const raw = localStorage.getItem(STORAGE_KEY);
  if (!raw) return null;

  try {
    const parsed = JSON.parse(raw) as TokenSet;
    if (!parsed.accessToken || !parsed.idToken || !parsed.expiresAt) return null;
    return parsed;
  } catch {
    localStorage.removeItem(STORAGE_KEY);
    return null;
  }
};

const saveTokens = (tokens: TokenSet): void => {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(tokens));
};

export const clearTokens = (): void => {
  localStorage.removeItem(STORAGE_KEY);
};

const tokenEndpoint = `https://${cognitoConfig.domain}/oauth2/token`;
const authorizeEndpoint = `https://${cognitoConfig.domain}/oauth2/authorize`;
const logoutEndpoint = `https://${cognitoConfig.domain}/logout`;

export const signInWithRedirect = async (): Promise<void> => {
  const verifier = randomString(64);
  const challenge = await sha256(verifier);
  sessionStorage.setItem(VERIFIER_KEY, verifier);

  const query = new URLSearchParams({
    client_id: cognitoConfig.userPoolClientId,
    response_type: "code",
    scope: cognitoConfig.scopes.join(" "),
    redirect_uri: cognitoConfig.redirectSignIn,
    code_challenge_method: "S256",
    code_challenge: challenge,
  });

  window.location.assign(`${authorizeEndpoint}?${query.toString()}`);
};

const exchangeCode = async (code: string, verifier: string): Promise<TokenSet> => {
  const response = await fetch(tokenEndpoint, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "authorization_code",
      code,
      client_id: cognitoConfig.userPoolClientId,
      redirect_uri: cognitoConfig.redirectSignIn,
      code_verifier: verifier,
    }),
  });

  if (!response.ok) {
    throw new Error("Unable to complete sign in. Please try again.");
  }

  const json = await response.json();
  return {
    accessToken: json.access_token,
    idToken: json.id_token,
    refreshToken: json.refresh_token,
    expiresAt: Date.now() + Number(json.expires_in) * 1000,
    tokenType: json.token_type,
  };
};

export const handleSignInCallback = async (): Promise<void> => {
  const url = new URL(window.location.href);
  const error = url.searchParams.get("error_description") ?? url.searchParams.get("error");
  if (error) {
    throw new Error(decodeURIComponent(error));
  }

  const code = url.searchParams.get("code");
  if (!code) return;

  const verifier = sessionStorage.getItem(VERIFIER_KEY);
  if (!verifier) {
    throw new Error("Your sign in session expired. Please sign in again.");
  }

  const tokens = await exchangeCode(code, verifier);
  saveTokens(tokens);
  sessionStorage.removeItem(VERIFIER_KEY);
  window.history.replaceState({}, document.title, window.location.pathname);
};

export const refreshSession = async (): Promise<TokenSet | null> => {
  const tokens = loadTokens();
  if (!tokens?.refreshToken) return tokens;
  if (tokens.expiresAt > Date.now() + 60_000) return tokens;

  const response = await fetch(tokenEndpoint, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "refresh_token",
      refresh_token: tokens.refreshToken,
      client_id: cognitoConfig.userPoolClientId,
    }),
  });

  if (!response.ok) {
    clearTokens();
    return null;
  }

  const json = await response.json();
  const refreshed = {
    ...tokens,
    accessToken: json.access_token,
    idToken: json.id_token ?? tokens.idToken,
    expiresAt: Date.now() + Number(json.expires_in) * 1000,
    tokenType: json.token_type,
  };
  saveTokens(refreshed);
  return refreshed;
};

export const signOut = (): void => {
  clearTokens();
  const query = new URLSearchParams({
    client_id: cognitoConfig.userPoolClientId,
    logout_uri: cognitoConfig.redirectSignOut,
  });

  window.location.assign(`${logoutEndpoint}?${query.toString()}`);
};
