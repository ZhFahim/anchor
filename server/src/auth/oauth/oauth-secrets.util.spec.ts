import { createHash } from 'crypto';
import { describe, expect, it } from 'vitest';
import {
  hashSecret,
  isPkceChallenge,
  pkceMatches,
  randomSecret,
  secretMatches,
} from './oauth-secrets.util';

const challengeOf = (verifier: string) =>
  createHash('sha256').update(verifier).digest('base64url');

describe('secrets', () => {
  it('makes a new secret every time, with its prefix', () => {
    const first = randomSecret('anchor_at_');
    expect(first).toMatch(/^anchor_at_[A-Za-z0-9_-]{43}$/);
    expect(randomSecret('anchor_at_')).not.toBe(first);
  });

  it('matches a secret against its hash only', () => {
    const secret = randomSecret();
    expect(secretMatches(hashSecret(secret), secret)).toBe(true);
    expect(secretMatches(hashSecret(secret), `${secret}x`)).toBe(false);
    expect(secretMatches('', secret)).toBe(false);
  });
});

describe('PKCE', () => {
  // The example from RFC 7636, appendix B.
  const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
  const challenge = 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM';

  it('accepts the verifier a challenge was made from', () => {
    expect(challengeOf(verifier)).toBe(challenge);
    expect(pkceMatches(challenge, verifier)).toBe(true);
  });

  it('refuses any other verifier', () => {
    expect(pkceMatches(challenge, `${verifier}x`)).toBe(false);
    expect(pkceMatches(challenge, 'short')).toBe(false);
    expect(pkceMatches(challenge, '')).toBe(false);
    // A plain challenge is not accepted as its own verifier.
    expect(pkceMatches(challenge, challenge)).toBe(false);
  });

  it('knows the shape of an S256 challenge', () => {
    expect(isPkceChallenge(challenge)).toBe(true);
    expect(isPkceChallenge(challenge.slice(1))).toBe(false);
    expect(isPkceChallenge(`${challenge.slice(1)}=`)).toBe(false);
  });
});
