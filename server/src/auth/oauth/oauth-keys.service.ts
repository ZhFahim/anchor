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

  private async loadKeysOnce(): Promise<void> {
    const row = await this.prisma.settings.findUnique({
      where: { key: SETTINGS_KEY },
    });
    if (row) {
      try {
        const stored = JSON.parse(row.value) as StoredKeys;
        this.publicKey = (await importJWK(
          stored.publicJwk,
          'RS256',
        )) as CryptoKey;
        this.privateKey = (await importJWK(
          stored.privateJwk,
          'RS256',
        )) as CryptoKey;
        this.kid = stored.kid;
        return;
      } catch (error) {
        this.logger.warn(
          `Stored OAuth keys were unreadable; regenerating. ${String(error)}`,
        );
      }
    }

    const { publicKey, privateKey } = await generateKeyPair('RS256', {
      extractable: true,
    });
    const publicJwk = await exportJWK(publicKey);
    const privateJwk = await exportJWK(privateKey);
    const kid = await calculateJwkThumbprint(publicJwk, 'sha256');
    this.publicKey = publicKey;
    this.privateKey = privateKey;
    this.kid = kid;

    await this.prisma.settings.upsert({
      where: { key: SETTINGS_KEY },
      update: { value: JSON.stringify({ kid, publicJwk, privateJwk }) },
      create: {
        key: SETTINGS_KEY,
        value: JSON.stringify({ kid, publicJwk, privateJwk }),
      },
    });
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
