/**
 * Shared OIDC types.
 */

import type { ProviderSession } from '../sessions/session.service';

export interface OidcUserClaims {
  email: string;
  /** The provider's `email_verified`; anything but true counts as no. */
  emailVerified: boolean;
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
  /** Signing out of Anchor or of the provider signs out of both. */
  syncSignOut: boolean;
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

export interface OidcSignIn {
  userId: string;
  redirectUrl: string;
  provider?: ProviderSession;
}
