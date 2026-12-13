export type TokenAccess = "readOnly" | "readWrite";

export interface AiAppsStatus {
  isEnabled: boolean;
  /** The address an AI app connects to. */
  url: string;
}

export interface ConnectedApp {
  id: string;
  appName: string;
  access: TokenAccess;
  createdAt: string;
  lastUsedAt: string | null;
}

/** What an app put on the approval page's address (OAuth 2.1). */
export interface AuthorizationRequest {
  client_id: string;
  redirect_uri: string;
  response_type?: string;
  code_challenge?: string;
  code_challenge_method?: string;
  scope?: string;
  state?: string;
}

export interface AuthorizationDetails {
  appName: string;
  /** A host, or an app link like "cursor://". */
  returnsTo: string;
  canEdit: boolean;
}
