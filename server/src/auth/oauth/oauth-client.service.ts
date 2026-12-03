import { Injectable } from '@nestjs/common';
import { createHash, randomBytes, timingSafeEqual } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import type { OAuthClient } from 'src/generated/prisma/client';

export interface OAuthClientRegistration {
  /** List of valid redirect URIs. */
  redirect_uris: string[];
  /** Optional client_name. */
  client_name?: string;
  /** Token endpoint auth method (default client_secret_post). */
  token_endpoint_auth_method?: 'client_secret_post' | 'none';
  /** Requested scopes (subset of read-only/read-write). */
  scope?: string;
}

const hash = (secret: string): string =>
  createHash('sha256').update(secret).digest('hex');

const hashMatches = (storedHex: string, presented: string): boolean => {
  const a = Buffer.from(storedHex, 'hex');
  const b = Buffer.from(hash(presented), 'hex');
  return a.length === b.length && timingSafeEqual(a, b);
};

/**
 * Accepts only http(s) URLs without a fragment. Fragments would break the
 * code/state query-string append done at the end of the consent flow, and
 * dangerous schemes (`javascript:`, `data:`, …) must be rejected. Custom
 * schemes (`cursor://`, `vscode://`) are rejected for now; native clients can
 * use a loopback redirect (RFC 8252).
 */
export const isValidRedirectUri = (uri: string): boolean => {
  try {
    const parsed = new URL(uri);
    // Reject any fragment; `new URL('https://x/#').hash` is "" so check the raw.
    if (uri.includes('#')) return false;
    return parsed.protocol === 'http:' || parsed.protocol === 'https:';
  } catch {
    return false;
  }
};

/**
 * Dynamic client registration for the OAuth AS (RFC 7591). Registers a client
 * (issuing a client_id and, for confidential clients, a client_secret shown
 * exactly once), and looks clients up for the authorize/token flows. Secrets
 * are stored hashed (SHA-256; they are high-entropy server-generated values).
 */
@Injectable()
export class OAuthClientService {
  constructor(private readonly prisma: PrismaService) {}

  private static gen(prefix: string, n = 32): string {
    return `${prefix}_${randomBytes(n).toString('base64url')}`;
  }

  async register(input: OAuthClientRegistration): Promise<{
    client_id: string;
    client_secret?: string;
    redirect_uris: string[];
    token_endpoint_auth_method: string;
    scope: string;
    client_name?: string;
  }> {
    const clientId = OAuthClientService.gen('anchor-oauth');
    const confidential =
      (input.token_endpoint_auth_method ?? 'client_secret_post') ===
      'client_secret_post';
    const clientSecret = confidential ? OAuthClientService.gen('sec') : null;

    const scopes = input.scope
      ? input.scope
          .split(/\s+/)
          .filter((s) => s === 'read-only' || s === 'read-write')
      : ['read-only'];
    const effectiveScopes = scopes.length ? scopes : ['read-only'];

    const created = await this.prisma.oAuthClient.create({
      data: {
        clientId,
        clientSecret: clientSecret ? hash(clientSecret) : null,
        name: input.client_name ?? 'Unnamed',
        redirectUris: input.redirect_uris ?? [],
        scopes: effectiveScopes,
        isConfidential: confidential,
      },
    });

    return {
      client_id: created.clientId,
      ...(clientSecret ? { client_secret: clientSecret } : {}),
      redirect_uris: created.redirectUris,
      token_endpoint_auth_method: confidential ? 'client_secret_post' : 'none',
      scope: effectiveScopes.join(' '),
      client_name: created.name,
    };
  }

  async validateCredentials(
    clientId: string,
    clientSecret?: string,
  ): Promise<OAuthClient | null> {
    const client = await this.prisma.oAuthClient.findUnique({
      where: { clientId },
    });
    if (!client) return null;
    // Confidential clients must present a matching secret; public (PKCE) clients need none.
    if (
      client.isConfidential &&
      (!clientSecret ||
        !client.clientSecret ||
        !hashMatches(client.clientSecret, clientSecret))
    )
      return null;
    return client;
  }

  /**
   * Look up a client by id only, without client authentication. Used by the
   * authorization endpoint, which identifies (not authenticates) the client;
   * the secret is only checked at the token endpoint.
   */
  async findById(clientId: string): Promise<OAuthClient | null> {
    return this.prisma.oAuthClient.findUnique({ where: { clientId } });
  }
}
