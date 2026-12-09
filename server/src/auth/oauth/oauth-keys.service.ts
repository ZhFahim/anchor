import { Inject, Injectable, Logger, OnModuleInit } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import {
  SignJWT,
  calculateJwkThumbprint,
  exportJWK,
  generateKeyPair,
  importJWK,
  jwtVerify,
  type JWK,
} from 'jose';
import { Prisma } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AppConfig, McpConfig } from '../../config/configuration';

const SETTINGS_KEY = 'oauth_jwks';
const ACCESS_TOKEN_TTL = '15m';

interface StoredKeys {
  kid: string;
  publicJwk: JWK;
  privateJwk: JWK;
}

export interface OAuthAccessTokenClaims {
  sub: string;
  clientId: string;
  scope: 'read-only' | 'read-write';
}

/**
 * OAuth 2.1 authorization-server signing keys.
 *
 * Access tokens are RS256 JWTs signed with a persistent RSA keypair (managed
 * here with `jose`, the standard library for JOSE on Node). The keypair is
 * generated on first use and stored in the Settings table so tokens survive
 * restarts; the public half is exposed at `/.well-known/jwks.json`.
 */
@Injectable()
export class OAuthKeysService implements OnModuleInit {
  private readonly logger = new Logger(OAuthKeysService.name);
  private publicKey: CryptoKey | null = null;
  private privateKey: CryptoKey | null = null;
  private kid = '';
  private loadPromise: Promise<void> | null = null;

  constructor(
    private readonly prisma: PrismaService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
    @Inject(McpConfig.KEY)
    private readonly mcpConfig: ConfigType<typeof McpConfig>,
  ) {}

  /** The issuer external clients address; MCP_PUBLIC_URL overrides APP_URL. */
  private get issuer(): string {
    return this.mcpConfig.publicUrl ?? this.appConfig.appUrl;
  }

  async onModuleInit(): Promise<void> {
    await this.ensureLoaded();
  }

  private loadKeys(): Promise<void> {
    // Dedupe concurrent loads (cold start across multiple instances / requests)
    // so they don't each generate and persist a different keypair.
    if (!this.loadPromise) {
      this.loadPromise = this.loadKeysOnce().finally(() => {
        this.loadPromise = null;
      });
    }
    return this.loadPromise;
  }

  /** Load a stored keypair; false when the stored value is unreadable. */
  private async importStored(value: string): Promise<boolean> {
    try {
      const stored = JSON.parse(value) as StoredKeys;
      const publicKey = (await importJWK(
        stored.publicJwk,
        'RS256',
      )) as CryptoKey;
      const privateKey = (await importJWK(
        stored.privateJwk,
        'RS256',
      )) as CryptoKey;
      this.publicKey = publicKey;
      this.privateKey = privateKey;
      this.kid = stored.kid;
      return true;
    } catch {
      return false;
    }
  }

  private async loadKeysOnce(): Promise<void> {
    const row = await this.prisma.settings.findUnique({
      where: { key: SETTINGS_KEY },
    });
    if (row && (await this.importStored(row.value))) return;
    if (row) {
      this.logger.warn('Stored OAuth keys were unreadable; replacing them.');
    }

    const { publicKey, privateKey } = await generateKeyPair('RS256', {
      extractable: true,
    });
    const publicJwk = await exportJWK(publicKey);
    const privateJwk = await exportJWK(privateKey);
    const kid = await calculateJwkThumbprint(publicJwk, 'sha256');
    const value = JSON.stringify({ kid, publicJwk, privateJwk });

    // Several instances can start on an empty database at once. Only one of
    // them may put its keys there; the rest use the keys that won.
    let stored = false;
    try {
      if (row) {
        // Replace the unreadable row only while it still holds the value that
        // was read, so two instances replacing it cannot overwrite each other.
        const { count } = await this.prisma.settings.updateMany({
          where: { key: SETTINGS_KEY, value: row.value },
          data: { value },
        });
        stored = count === 1;
      } else {
        await this.prisma.settings.create({
          data: { key: SETTINGS_KEY, value },
        });
        stored = true;
      }
    } catch (error) {
      // P2002 = unique constraint violation: another instance created the
      // row first.
      if (
        !(error instanceof Prisma.PrismaClientKnownRequestError) ||
        error.code !== 'P2002'
      ) {
        throw error;
      }
    }

    if (stored) {
      this.publicKey = publicKey;
      this.privateKey = privateKey;
      this.kid = kid;
      return;
    }

    const winner = await this.prisma.settings.findUnique({
      where: { key: SETTINGS_KEY },
    });
    if (!winner || !(await this.importStored(winner.value))) {
      throw new Error('OAuth signing keys could not be loaded');
    }
  }

  /** Public JWK for the `/.well-known/jwks.json` document. */
  async publicJwk(): Promise<JWK> {
    await this.ensureLoaded();
    if (!this.publicKey) throw new Error('OAuth keys are not initialized');
    const jwk = await exportJWK(this.publicKey);
    return { ...jwk, kid: this.kid, use: 'sig', alg: 'RS256' };
  }

  /** Issue a scope-bound RS256 access token. */
  async signAccessToken(claims: OAuthAccessTokenClaims): Promise<string> {
    await this.ensureLoaded();
    if (!this.privateKey) throw new Error('OAuth keys are not initialized');
    return new SignJWT({
      client_id: claims.clientId,
      scope: claims.scope,
    })
      .setProtectedHeader({ alg: 'RS256', typ: 'at+jwt', kid: this.kid })
      .setSubject(claims.sub)
      .setIssuer(this.issuer)
      .setIssuedAt()
      .setExpirationTime(ACCESS_TOKEN_TTL)
      .sign(this.privateKey);
  }

  /** Verify an OAuth access token, returning its subject + scope, or null. */
  async verifyAccessToken(
    token: string,
  ): Promise<OAuthAccessTokenClaims | null> {
    await this.ensureLoaded();
    if (!this.publicKey) return null;
    try {
      const { payload } = await jwtVerify(token, this.publicKey, {
        algorithms: ['RS256'],
        issuer: this.issuer,
      });
      const scope = payload.scope === 'read-write' ? 'read-write' : 'read-only';
      if (typeof payload.sub !== 'string' || !payload.sub) return null;
      return {
        sub: payload.sub,
        clientId:
          typeof payload.client_id === 'string' ? payload.client_id : '',
        scope,
      };
    } catch {
      return null;
    }
  }

  private async ensureLoaded(): Promise<void> {
    if (!this.publicKey || !this.privateKey) {
      await this.loadKeys();
    }
  }
}
