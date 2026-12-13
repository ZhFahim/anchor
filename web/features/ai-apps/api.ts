import { api } from "@/lib/api/client";
import type {
  AiAppsStatus,
  AuthorizationDetails,
  AuthorizationRequest,
  ConnectedApp,
  TokenAccess,
} from "./types";

export async function getAiAppsStatus(): Promise<AiAppsStatus> {
  return api.get("api/mcp/status").json<AiAppsStatus>();
}

export async function getConnectedApps(): Promise<ConnectedApp[]> {
  return api.get("api/oauth/grants").json<ConnectedApp[]>();
}

export async function disconnectApp(id: string): Promise<void> {
  await api.delete(`api/oauth/grants/${encodeURIComponent(id)}`);
}

export async function getAuthorizationDetails(
  request: AuthorizationRequest,
): Promise<AuthorizationDetails> {
  return api
    .get("api/oauth/authorization", { searchParams: { ...request } })
    .json<AuthorizationDetails>();
}

export async function answerAuthorization(
  request: AuthorizationRequest,
  answer: { isAllowed: boolean; access?: TokenAccess },
): Promise<{ redirectTo: string }> {
  return api
    .post("api/oauth/authorization", { json: { ...request, ...answer } })
    .json<{ redirectTo: string }>();
}
