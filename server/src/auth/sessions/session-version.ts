/** Tokens from before the `sv` claim count as version 0. */
export function isSessionRevoked(
  tokenVersion: unknown,
  sessionVersion: number,
): boolean {
  return (tokenVersion ?? 0) !== sessionVersion;
}
