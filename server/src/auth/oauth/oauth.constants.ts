import { TokenAccess } from '../../generated/prisma/enums';

export const OAUTH_SCOPE_READ = 'notes:read';
export const OAUTH_SCOPE_WRITE = 'notes:write';
export const OAUTH_SCOPES = [OAUTH_SCOPE_READ, OAUTH_SCOPE_WRITE];

export const OAUTH_CODE_TTL_MS = 5 * 60 * 1000;

export const OAUTH_ACCESS_TOKEN_TTL_SECONDS = 60 * 60;

// Counted from the last refresh, so an app in use stays connected.
export const OAUTH_REFRESH_TOKEN_VALIDITY_DAYS = 90;

// How long the refresh token before the current one still works.
export const OAUTH_REFRESH_RETRY_WINDOW_MS = 60 * 1000;

// lastUsedAt is written at most this often.
export const OAUTH_LAST_USED_STEP_MS = 5 * 60 * 1000;

export const OAUTH_CLIENT_NAME_MAX_LENGTH = 80;
export const OAUTH_REDIRECT_URI_MAX_COUNT = 10;
export const OAUTH_REDIRECT_URI_MAX_LENGTH = 2000;

// Registration is open to anyone, so only this many apps nobody has allowed
// yet are kept; a newer one pushes the oldest out.
export const OAUTH_UNAPPROVED_CLIENTS_KEPT = 100;

// An app nobody allowed is forgotten after this long.
export const OAUTH_UNUSED_CLIENT_RETENTION_DAYS = 7;

export const OAUTH_ACCESS_TOKEN_PREFIX = 'anchor_at_';
export const OAUTH_REFRESH_TOKEN_PREFIX = 'anchor_rt_';

/** The scope string for an access level, as OAuth responses carry it. */
export const scopeOf = (access: TokenAccess): string =>
  access === TokenAccess.readWrite
    ? `${OAUTH_SCOPE_READ} ${OAUTH_SCOPE_WRITE}`
    : OAUTH_SCOPE_READ;

/**
 * The most a request may be given. A request that names no scope may be given
 * everything; one that names scopes is held to them.
 */
export const requestedAccess = (scope: string | undefined): TokenAccess => {
  const scopes = (scope ?? '').split(/\s+/).filter(Boolean);
  return scopes.length === 0 || scopes.includes(OAUTH_SCOPE_WRITE)
    ? TokenAccess.readWrite
    : TokenAccess.readOnly;
};
