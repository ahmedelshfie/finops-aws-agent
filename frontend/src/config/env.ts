export type CognitoConfig = {
  region: string;
  userPoolId: string;
  userPoolClientId: string;
  identityPoolId: string;
  domain: string;
  redirectSignIn: string;
  redirectSignOut: string;
  scopes: string[];
};

const required = (name: string, value: string | undefined): string => {
  if (!value) {
    throw new Error(`Missing required environment variable: ${name}`);
  }

  return value;
};

export const cognitoConfig: CognitoConfig = {
  region: required("VITE_AWS_REGION", import.meta.env.VITE_AWS_REGION),
  userPoolId: required("VITE_USER_POOL_ID", import.meta.env.VITE_USER_POOL_ID),
  userPoolClientId: required("VITE_USER_POOL_CLIENT_ID", import.meta.env.VITE_USER_POOL_CLIENT_ID),
  identityPoolId: required("VITE_IDENTITY_POOL_ID", import.meta.env.VITE_IDENTITY_POOL_ID),
  domain: required("VITE_COGNITO_DOMAIN", import.meta.env.VITE_COGNITO_DOMAIN),
  redirectSignIn: required("VITE_COGNITO_REDIRECT_SIGN_IN", import.meta.env.VITE_COGNITO_REDIRECT_SIGN_IN),
  redirectSignOut: required("VITE_COGNITO_REDIRECT_SIGN_OUT", import.meta.env.VITE_COGNITO_REDIRECT_SIGN_OUT),
  scopes: (import.meta.env.VITE_COGNITO_SCOPES ?? "openid,email,profile")
    .split(",")
    .map((scope: string) => scope.trim())
    .filter(Boolean),
};

/**
 * ARN of the AgentCore Runtime endpoint — used by the frontend to invoke
 * the agent via AWS SDK (Bedrock AgentCore InvokeAgentRuntime + SigV4).
 * Populated at build time by Amplify from the Terraform output.
 */
export const agentRuntimeEndpointArn: string =
  import.meta.env.VITE_AGENT_RUNTIME_ENDPOINT_ARN ?? "";
