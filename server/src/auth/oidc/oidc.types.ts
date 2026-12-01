/**
 * Shared OIDC types.
 */

export interface OidcUserClaims {
  email: string;
  name: string;
  subject: string;
  picture?: string;
}

export interface OidcConfig {
  enabled: boolean;
  providerName: string;
  issuerUrl?: string;
  clientId?: string;
  clientSecret?: string;
  disableInternalAuth: boolean;
}

interface OidcUserPayload {
  id: string;
  email: string;
  name: string;
  profileImage: string | null;
  isAdmin: boolean;
  status: string;
  createdAt: Date;
  updatedAt: Date;
}

export interface OidcAuthResult {
  access_token: string;
  refresh_token: string;
  user: OidcUserPayload & { hasPassword: boolean };
  redirectUrl: string;
}

/**
 * A provider sign-in that went through, kept behind the one-time code. The
 * session itself is handed out on exchange, after the two-factor check.
 */
export interface OidcSignIn {
  userId: string;
  redirectUrl: string;
}
