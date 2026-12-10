import { createHash, randomBytes, timingSafeEqual } from 'crypto';

const SECRET_BYTES = 32;

export const randomSecret = (prefix = ''): string =>
  `${prefix}${randomBytes(SECRET_BYTES).toString('base64url')}`;

/** Secrets here are long and random, so one SHA-256 pass is enough. */
export const hashSecret = (secret: string): string =>
  createHash('sha256').update(secret).digest('hex');

export const secretMatches = (hash: string, secret: string): boolean => {
  const expected = Buffer.from(hash, 'hex');
  const actual = Buffer.from(hashSecret(secret), 'hex');
  return expected.length === actual.length && timingSafeEqual(expected, actual);
};

const PKCE_VERIFIER = /^[A-Za-z0-9._~-]{43,128}$/;

/** RFC 7636, S256 only. */
export const pkceMatches = (challenge: string, verifier: string): boolean => {
  if (!PKCE_VERIFIER.test(verifier)) return false;
  const expected = Buffer.from(challenge);
  const actual = Buffer.from(
    createHash('sha256').update(verifier).digest('base64url'),
  );
  return expected.length === actual.length && timingSafeEqual(expected, actual);
};

export const isPkceChallenge = (value: string): boolean =>
  /^[A-Za-z0-9_-]{43}$/.test(value);
