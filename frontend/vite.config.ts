import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import path from "path";

// https://vitejs.dev/config/
export default defineConfig(({ mode }) => {
  const isMock = mode === "mock";

  return {
    plugins: [react()],
    resolve: {
      alias: {
        '@apiClient': isMock 
          ? path.resolve(__dirname, 'src/services/mockApiClient.ts') 
          : path.resolve(__dirname, 'src/services/apiClient.ts'),
        '@cognitoAuth': isMock 
          ? path.resolve(__dirname, 'src/auth/mockCognitoAuth.ts') 
          : path.resolve(__dirname, 'src/auth/cognitoAuth.ts'),
      }
    },
  build: {
    outDir: "dist",
    sourcemap: false,
  },
  // Define global types for Vite environment variables
  define: {
    'import.meta.env.VITE_AWS_REGION': JSON.stringify(process.env.VITE_AWS_REGION || ''),
    'import.meta.env.VITE_USER_POOL_ID': JSON.stringify(process.env.VITE_USER_POOL_ID || ''),
    'import.meta.env.VITE_USER_POOL_CLIENT_ID': JSON.stringify(process.env.VITE_USER_POOL_CLIENT_ID || ''),
    'import.meta.env.VITE_IDENTITY_POOL_ID': JSON.stringify(process.env.VITE_IDENTITY_POOL_ID || ''),
    'import.meta.env.VITE_COGNITO_DOMAIN': JSON.stringify(process.env.VITE_COGNITO_DOMAIN || ''),
    'import.meta.env.VITE_COGNITO_REDIRECT_SIGN_IN': JSON.stringify(process.env.VITE_COGNITO_REDIRECT_SIGN_IN || ''),
    'import.meta.env.VITE_COGNITO_REDIRECT_SIGN_OUT': JSON.stringify(process.env.VITE_COGNITO_REDIRECT_SIGN_OUT || ''),
    'import.meta.env.VITE_COGNITO_SCOPES': JSON.stringify(process.env.VITE_COGNITO_SCOPES || ''),
    'import.meta.env.VITE_AGENT_RUNTIME_ENDPOINT_ARN': JSON.stringify(process.env.VITE_AGENT_RUNTIME_ENDPOINT_ARN || ''),
    'import.meta.env.VITE_GATEWAY_URL': JSON.stringify(process.env.VITE_GATEWAY_URL || ''),
  },
  };
});
