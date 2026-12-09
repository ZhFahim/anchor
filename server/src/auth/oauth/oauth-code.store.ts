import { Injectable } from '@nestjs/common';
import { createHash, randomBytes } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';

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

const CONSENT_TTL_MS = 10 * 60 * 1000;

const hashOf = (value: string) =>
  createHash('sha256').update(value).digest('hex');

/**
 * OAuth authorization codes (PKCE) and the short-lived pending-consent
 * records that bridge the consent screen's GET → POST.
 *
 * Both live in the database, so every replica sees the same state and a
 * code or consent can be used exactly once across the whole deployment:
 * consuming is a delete, and only the request whose delete removes the row
 * wins. Rows are looked up by a hash of the code or consent id, so the
 * database never holds a usable credential. Abandoned rows are swept when
 * the next one is issued.
 */
@Injectable()
export class OAuthCodeStore {
  constructor(private readonly prisma: PrismaService) {}

  /** Drop expired rows so abandoned codes and consents don't accumulate. */
  private async sweep(now = new Date()): Promise<void> {
    await this.prisma.oAuthCode.deleteMany({
      where: { expiresAt: { lt: now } },
    });
    await this.prisma.oAuthConsent.deleteMany({
      where: { expiresAt: { lt: now } },
    });
  }

  async issue(
    input: Omit<OAuthAuthorizationCode, 'code' | 'used'>,
  ): Promise<{ code: string; authorizationCode: OAuthAuthorizationCode }> {
    await this.sweep();
    const code = randomBytes(32).toString('base64url');
    await this.prisma.oAuthCode.create({
      data: {
        codeHash: hashOf(code),
        userId: input.userId,
        clientId: input.clientId,
        redirectUri: input.redirectUri,
        codeChallenge: input.codeChallenge,
        scope: input.scope,
        expiresAt: new Date(input.expiresAt),
      },
    });
    return {
      code,
      authorizationCode: { ...input, code, used: false },
    };
  }

  /** Consume a code exactly once. Returns the code record or null if invalid/expired. */
  async consume(code: string): Promise<OAuthAuthorizationCode | null> {
    const row = await this.prisma.oAuthCode.findUnique({
      where: { codeHash: hashOf(code) },
    });
    if (!row || row.expiresAt.getTime() <= Date.now()) return null;
    const { count } = await this.prisma.oAuthCode.deleteMany({
      where: { id: row.id, expiresAt: { gt: new Date() } },
    });
    if (count !== 1) return null;
    return {
      code,
      userId: row.userId,
      clientId: row.clientId,
      redirectUri: row.redirectUri,
      codeChallenge: row.codeChallenge,
      scope: row.scope,
      expiresAt: row.expiresAt.getTime(),
      used: true,
    };
  }

  /** Store a pending consent request; returns its one-time id. */
  async storeConsent(
    input: Omit<PendingConsent, 'consentId' | 'expiresAt'>,
  ): Promise<string> {
    await this.sweep();
    const consentId = randomBytes(32).toString('base64url');
    await this.prisma.oAuthConsent.create({
      data: {
        consentHash: hashOf(consentId),
        userId: input.userId,
        clientId: input.clientId,
        clientName: input.clientName,
        redirectUri: input.redirectUri,
        codeChallenge: input.codeChallenge,
        scope: input.scope,
        state: input.state,
        expiresAt: new Date(Date.now() + CONSENT_TTL_MS),
      },
    });
    return consentId;
  }

  /** Read a pending consent without using it; null when it is gone or expired. */
  async peekConsent(consentId: string): Promise<PendingConsent | null> {
    const row = await this.prisma.oAuthConsent.findUnique({
      where: { consentHash: hashOf(consentId) },
    });
    if (!row || row.expiresAt.getTime() <= Date.now()) return null;
    return {
      consentId,
      userId: row.userId,
      clientId: row.clientId,
      clientName: row.clientName,
      redirectUri: row.redirectUri,
      codeChallenge: row.codeChallenge,
      scope: row.scope,
      state: row.state ?? undefined,
      expiresAt: row.expiresAt.getTime(),
    };
  }

  /** Consume a pending consent record exactly once. */
  async takeConsent(consentId: string): Promise<PendingConsent | null> {
    const row = await this.prisma.oAuthConsent.findUnique({
      where: { consentHash: hashOf(consentId) },
    });
    if (!row || row.expiresAt.getTime() <= Date.now()) return null;
    const { count } = await this.prisma.oAuthConsent.deleteMany({
      where: { id: row.id },
    });
    if (count !== 1) return null;
    return {
      consentId,
      userId: row.userId,
      clientId: row.clientId,
      clientName: row.clientName,
      redirectUri: row.redirectUri,
      codeChallenge: row.codeChallenge,
      scope: row.scope,
      state: row.state ?? undefined,
      expiresAt: row.expiresAt.getTime(),
    };
  }
}

export const PKCE = {
  /** OAuth 2.1 requires S256 challenge for confidential/public clients. */
  challenge(verifier: string): string {
    return createHash('sha256').update(verifier).digest('base64url');
  },
};
