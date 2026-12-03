import type { Prisma } from '../../generated/prisma/client';

/**
 * Signing out everywhere bumps `User.sessionVersion`; access tokens carry the
 * version they were issued under (`sv`) and stop working once it changes. A
 * counter, unlike the token's `iat` in whole seconds, also catches a token
 * issued in the same second as the sign-out. Tokens from before the claim
 * existed count as version 0.
 */
export function isSessionRevoked(
  tokenVersion: unknown,
  sessionVersion: number,
): boolean {
  const version = tokenVersion === undefined ? 0 : tokenVersion;
  return version !== sessionVersion;
}

/**
 * What a sign-out everywhere writes to the user row. Write it as the first
 * statement of the transaction that also deletes the refresh tokens: the
 * UPDATE takes the same row lock as `lockSessions`, so a refresh or sign-in
 * either finishes before it (and its tokens are deleted and outdated) or
 * starts after it (and finds them gone).
 */
export function revokeSessions(now = new Date()) {
  return {
    sessionsRevokedAt: now,
    sessionVersion: { increment: 1 },
  } satisfies Prisma.UserUpdateInput;
}

/**
 * Locks the user row for the rest of the transaction and returns what
 * issuing tokens needs; null when there is no such user.
 */
export async function lockSessions(
  tx: Prisma.TransactionClient,
  userId: string,
): Promise<{ sessionVersion: number; sessionsRevokedAt: Date | null } | null> {
  const rows = await tx.$queryRaw<
    { sessionVersion: number; sessionsRevokedAt: Date | null }[]
  >`SELECT "sessionVersion", "sessionsRevokedAt" FROM "User" WHERE "id" = ${userId} FOR UPDATE`;
  return rows[0] ?? null;
}
