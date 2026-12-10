import { Injectable } from '@nestjs/common';
import type { OAuthClient } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import {
  OAUTH_CLIENT_NAME_MAX_LENGTH,
  OAUTH_REDIRECT_URI_MAX_COUNT,
  OAUTH_UNAPPROVED_CLIENTS_KEPT,
  OAUTH_UNUSED_CLIENT_RETENTION_DAYS,
} from './oauth.constants';
import { OAuthError } from './oauth.error';
import { hashSecret, randomSecret, secretMatches } from './oauth-secrets.util';
import { isAllowedRedirectUri } from './redirect-uri.util';

const SECRET_AUTH_METHODS = ['client_secret_basic', 'client_secret_post'];
const AUTH_METHODS = ['none', ...SECRET_AUTH_METHODS];

export interface RegisteredClient {
  client_id: string;
  client_secret?: string;
  client_id_issued_at: number;
  client_secret_expires_at?: number;
  client_name: string;
  redirect_uris: string[];
  token_endpoint_auth_method: string;
  grant_types: string[];
  response_types: string[];
}

/** Apps register themselves before asking anyone for access (RFC 7591). */
@Injectable()
export class OAuthClientService {
  constructor(private readonly prisma: PrismaService) {}

  async register(metadata: Record<string, unknown>): Promise<RegisteredClient> {
    const redirectUris = metadata.redirect_uris;
    if (
      !Array.isArray(redirectUris) ||
      redirectUris.length === 0 ||
      redirectUris.length > OAUTH_REDIRECT_URI_MAX_COUNT ||
      !redirectUris.every(
        (uri): uri is string =>
          typeof uri === 'string' && isAllowedRedirectUri(uri),
      )
    ) {
      throw new OAuthError(
        'invalid_redirect_uri',
        `redirect_uris must hold 1 to ${OAUTH_REDIRECT_URI_MAX_COUNT} addresses without a fragment`,
      );
    }

    const authMethod = metadata.token_endpoint_auth_method ?? 'none';
    if (typeof authMethod !== 'string' || !AUTH_METHODS.includes(authMethod)) {
      throw new OAuthError(
        'invalid_client_metadata',
        `token_endpoint_auth_method must be one of ${AUTH_METHODS.join(', ')}`,
      );
    }

    const secret = SECRET_AUTH_METHODS.includes(authMethod)
      ? randomSecret()
      : null;
    const client = await this.prisma.oAuthClient.create({
      data: {
        name: cleanName(metadata.client_name),
        redirectUris: [...new Set(redirectUris)],
        secretHash: secret ? hashSecret(secret) : null,
      },
    });
    await this.dropOldestUnapproved();

    return {
      client_id: client.id,
      ...(secret ? { client_secret: secret, client_secret_expires_at: 0 } : {}),
      client_id_issued_at: Math.floor(client.createdAt.getTime() / 1000),
      client_name: client.name,
      redirect_uris: client.redirectUris,
      token_endpoint_auth_method: authMethod,
      grant_types: ['authorization_code', 'refresh_token'],
      response_types: ['code'],
    };
  }

  find(clientId: string): Promise<OAuthClient | null> {
    return this.prisma.oAuthClient.findUnique({ where: { id: clientId } });
  }

  /** The client, once it has proved itself where it has a secret to prove. */
  async authenticate(
    clientId: string | undefined,
    secret: string | undefined,
  ): Promise<OAuthClient> {
    const client = clientId ? await this.find(clientId) : null;
    if (
      !client ||
      (client.secretHash !== null &&
        (!secret || !secretMatches(client.secretHash, secret)))
    ) {
      throw new OAuthError('invalid_client', 'Client authentication failed');
    }
    return client;
  }

  async deleteUnused(): Promise<number> {
    const before = new Date();
    before.setDate(before.getDate() - OAUTH_UNUSED_CLIENT_RETENTION_DAYS);
    const { count } = await this.prisma.oAuthClient.deleteMany({
      where: { authorizedAt: null, createdAt: { lt: before } },
    });
    return count;
  }

  // Registration is open to anyone, so only the newest apps nobody has
  // allowed yet are kept. Apps someone allowed are never dropped here.
  private async dropOldestUnapproved(): Promise<void> {
    const [oldestKept] = await this.prisma.oAuthClient.findMany({
      where: { authorizedAt: null },
      orderBy: { createdAt: 'desc' },
      skip: OAUTH_UNAPPROVED_CLIENTS_KEPT - 1,
      take: 1,
      select: { createdAt: true },
    });
    if (!oldestKept) return;
    await this.prisma.oAuthClient.deleteMany({
      where: { authorizedAt: null, createdAt: { lt: oldestKept.createdAt } },
    });
  }
}

/** One line of plain text; empty when the app gave no usable name. */
function cleanName(value: unknown): string {
  if (typeof value !== 'string') return '';
  return value
    .replace(/[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]+/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, OAUTH_CLIENT_NAME_MAX_LENGTH);
}
