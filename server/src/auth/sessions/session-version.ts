/** What an access token says about the session it belongs to. */
export interface SessionClaims {
  sv?: unknown;
  sid?: unknown;
}

/** Tokens from before the `sv` claim count as version 0. */
export function isSessionRevoked(
  tokenVersion: unknown,
  sessionVersion: number,
): boolean {
  return (tokenVersion ?? 0) !== sessionVersion;
}

/** Selects what `hasSessionEnded` reads, next to the person's other fields. */
export function sessionCheckSelect(claims: SessionClaims) {
  return {
    sessionVersion: true,
    refreshTokens: {
      where: { sessionId: typeof claims.sid === 'string' ? claims.sid : '' },
      select: { id: true },
      take: 1,
    },
  } as const;
}

/**
 * True once a sign-out everywhere or the end of this one session happened.
 * Tokens from before the `sid` claim aren't tied to a session.
 */
export function hasSessionEnded(
  claims: SessionClaims,
  row: { sessionVersion: number; refreshTokens: unknown[] },
): boolean {
  if (isSessionRevoked(claims.sv, row.sessionVersion)) return true;
  return typeof claims.sid === 'string' && row.refreshTokens.length === 0;
}
