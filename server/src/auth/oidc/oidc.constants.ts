/**
 * Constants for OIDC module
 */

// Standard user fields for OIDC user queries
export const OIDC_USER_SELECT = {
  id: true,
  email: true,
  name: true,
  profileImage: true,
  isAdmin: true,
  status: true,
  createdAt: true,
  updatedAt: true,
} as const;

// Content type to file extension mapping for profile images
export const CONTENT_TYPE_EXT_MAP: Record<string, string> = {
  'image/jpeg': '.jpg',
  'image/png': '.png',
  'image/gif': '.gif',
  'image/webp': '.webp',
};

export const PROVIDER_PICTURE_TIMEOUT_MS = 5000;

// The state a provider sends back after signing out, to the callback URL.
export const SIGNED_OUT_STATE = 'signed-out';

// Back-channel logout tokens: the event they must carry, and how old they may be.
export const BACKCHANNEL_LOGOUT_EVENT =
  'http://schemas.openid.net/event/backchannel-logout';
export const LOGOUT_TOKEN_MAX_AGE = '10m';
export const LOGOUT_TOKEN_CLOCK_TOLERANCE_SECONDS = 60;
