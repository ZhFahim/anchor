import { Injectable } from '@nestjs/common';
import { createHash, randomBytes } from 'crypto';

export interface OAuthAuthorizationCode {
  code: string;
  userId: string;
  clientId: string;
  redirectUri: string;
  /** Base64url SHA-256 of the PKCE code_verifier (S256), or null if not used. */
  codeChallenge: string | null;
  /** Scope string the user approved (space-separated OAuth scopes). */
  scope: string;
  expiresAt: number;
  used: boolean;
}

export interface PendingConsent {
  consentId: string;
  userId: string;
  clientId: string;
  clientName: string;
  redirectUri: string;
  codeChallenge: string;
  scope: string;
  state?: string;
  expiresAt: number;
}

/**
 * In-memory store for OAuth authorization codes (PKCE) and the short-lived
 * pending-consent records that bridge the consent form's GET → POST. Codes are
 * single-use and short-lived; consent records are single-use and very short-lived.
 * In a multi-instance deployment these are stand-ins for DB tables; both are
 * inherently short-lived.
 */
@Injectable()
export class OAuthCodeStore {
  private readonly codes = new Map<string, OAuthAuthorizationCode>();
  private readonly consent = new Map<string, PendingConsent>();
  private lastSweep = 0;

  private static random(n = 32): string {
    return randomBytes(n).toString('base64url');
  }

  /** Drop expired entries so abandoned codes/consents don't accumulate. */
  private sweep(now = Date.now()): void {
    if (now - this.lastSweep < 60_000) return;
    this.lastSweep = now;
    for (const [key, rec] of this.codes) {
      if (rec.expiresAt < now) this.codes.delete(key);
    }
    for (const [key, rec] of this.consent) {
      if (rec.expiresAt < now) this.consent.delete(key);
    }
  }

  issue(input: Omit<OAuthAuthorizationCode, 'code' | 'used'>): {
    code: string;
    authorizationCode: OAuthAuthorizationCode;
  } {
    this.sweep();
    const code = OAuthCodeStore.random(32);
    const authorizationCode: OAuthAuthorizationCode = {
      ...input,
      code,
      used: false,
    };
    this.codes.set(code, authorizationCode);
    return { code, authorizationCode };
  }

  /** Consume a code exactly once. Returns the code record or null if invalid/expired. */
  consume(code: string): OAuthAuthorizationCode | null {
    const rec = this.codes.get(code);
    if (!rec) return null;
    this.codes.delete(code);
    if (rec.used || rec.expiresAt < Date.now()) return null;
    rec.used = true;
    return rec;
  }

  /** Store a pending consent request; returns its one-time id. */
  storeConsent(input: Omit<PendingConsent, 'consentId' | 'expiresAt'>): string {
    this.sweep();
    const consentId = OAuthCodeStore.random(32);
    this.consent.set(consentId, {
      ...input,
      consentId,
      expiresAt: Date.now() + 10 * 60 * 1000,
    });
    return consentId;
  }

  /** Consume a pending consent record exactly once. */
  takeConsent(consentId: string): PendingConsent | null {
    const rec = this.consent.get(consentId);
    if (!rec) return null;
    this.consent.delete(consentId);
    if (rec.expiresAt < Date.now()) return null;
    return rec;
  }
}

export const PKCE = {
  /** OAuth 2.1 requires S256 challenge for confidential/public clients. */
  challenge(verifier: string): string {
    return createHash('sha256').update(verifier).digest('base64url');
  },
};
