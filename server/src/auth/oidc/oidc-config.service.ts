import { Inject, Injectable, Logger, ForbiddenException } from '@nestjs/common';
import { ConfigService, type ConfigType } from '@nestjs/config';
import { AppConfig } from '../../config/configuration';
import { PrismaService } from '../../prisma/prisma.service';
import type { OidcConfig } from './oidc.types';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';

@Injectable()
export class OidcConfigService {
  private readonly logger = new Logger(OidcConfigService.name);

  constructor(
    private configService: ConfigService,
    private prisma: PrismaService,
    @Inject(AppConfig.KEY)
    private appConfig: ConfigType<typeof AppConfig>,
  ) {}

  /**
   * Check if OIDC is locked by environment variables.
   */
  private isLockedByEnv(): boolean {
    const oidcEnabled = this.configService.get<string>('OIDC_ENABLED');
    const issuerUrl = this.configService.get<string>('OIDC_ISSUER_URL');
    const clientId = this.configService.get<string>('OIDC_CLIENT_ID');
    return oidcEnabled !== undefined && !!issuerUrl && !!clientId;
  }

  /**
   * Get OIDC configuration.
   */
  async getConfig(): Promise<OidcConfig> {
    if (this.isLockedByEnv()) {
      return this.getConfigFromEnv();
    }
    return this.getConfigFromDb();
  }

  private getConfigFromEnv(): OidcConfig {
    const enabled = this.getBooleanEnv('OIDC_ENABLED', false) ?? false;

    if (!enabled) {
      return {
        enabled: false,
        providerName: 'OIDC Provider',
        disableInternalAuth: false,
        syncSignOut: false,
      };
    }

    const issuerUrl = this.configService.get<string>('OIDC_ISSUER_URL')!.trim();
    const clientId = this.configService.get<string>('OIDC_CLIENT_ID')!;
    const clientSecret = this.configService.get<string>('OIDC_CLIENT_SECRET');
    const providerName =
      this.configService.get<string>('OIDC_PROVIDER_NAME') || 'OIDC Provider';
    const disableInternalAuth =
      this.getBooleanEnv('DISABLE_INTERNAL_AUTH', false) ?? false;
    const syncSignOut =
      this.getBooleanEnv('OIDC_SYNC_SIGN_OUT', false) ?? false;

    if (!issuerUrl) {
      this.logger.warn(
        'OIDC is enabled but the issuer URL is empty after trimming',
      );
      return {
        enabled: false,
        providerName: 'OIDC Provider',
        disableInternalAuth: false,
        syncSignOut: false,
      };
    }

    return {
      enabled: true,
      providerName,
      issuerUrl,
      clientId,
      clientSecret,
      disableInternalAuth,
      syncSignOut,
    };
  }

  private async getConfigFromDb(): Promise<OidcConfig> {
    const dbSettings = await this.getDbSettings([
      'oidc_enabled',
      'oidc_provider_name',
      'oidc_issuer_url',
      'oidc_client_id',
      'oidc_client_secret',
      'oidc_disable_internal_auth',
      'oidc_sync_sign_out',
    ]);

    const enabled =
      dbSettings.get('oidc_enabled')?.toLowerCase() === 'true' || false;

    if (!enabled) {
      return {
        enabled: false,
        providerName: 'OIDC Provider',
        disableInternalAuth: false,
        syncSignOut: false,
      };
    }

    const issuerUrl = dbSettings.get('oidc_issuer_url')?.trim();
    const clientId = dbSettings.get('oidc_client_id');

    if (!issuerUrl || !clientId) {
      this.logger.warn(
        'OIDC is enabled in database but missing issuer URL or client ID',
      );
      return {
        enabled: false,
        providerName: 'OIDC Provider',
        disableInternalAuth: false,
        syncSignOut: false,
      };
    }

    const providerName =
      dbSettings.get('oidc_provider_name') || 'OIDC Provider';
    const clientSecret = dbSettings.get('oidc_client_secret');
    const disableInternalAuth =
      dbSettings.get('oidc_disable_internal_auth')?.toLowerCase() === 'true' ||
      false;
    const syncSignOut =
      dbSettings.get('oidc_sync_sign_out')?.toLowerCase() === 'true';

    return {
      enabled: true,
      providerName,
      issuerUrl,
      clientId,
      clientSecret,
      disableInternalAuth,
      syncSignOut,
    };
  }

  /**
   * Get application base URL (for redirects and callback URL).
   * Used by OIDC callback URL, frontend redirects, and redirect validation.
   */
  getAppUrl(): string {
    return this.appConfig.appUrl;
  }

  /**
   * OIDC redirect URI
   */
  getOidcCallbackUrl(): string {
    return `${this.getAppUrl()}/api/auth/oidc/callback`;
  }

  getBackChannelLogoutUrl(): string {
    return `${this.getAppUrl()}/api/auth/oidc/backchannel-logout`;
  }

  /**
   * Check if OIDC is enabled
   */
  async isEnabled(): Promise<boolean> {
    const config = await this.getConfig();
    return config.enabled && !!config.issuerUrl && !!config.clientId;
  }

  /**
   * Get public OIDC config
   */
  async getPublicConfig(): Promise<{
    enabled: boolean;
    providerName: string;
    issuerUrl?: string;
    clientId?: string;
    disableInternalAuth: boolean;
  }> {
    const config = await this.getConfig();
    const enabled = config.enabled && !!config.issuerUrl && !!config.clientId;
    return {
      enabled,
      providerName: config.providerName,
      issuerUrl: config.issuerUrl,
      clientId: config.clientId,
      disableInternalAuth: enabled && config.disableInternalAuth,
    };
  }

  /**
   * Get OIDC settings for admin UI
   */
  async getOidcSettings(): Promise<{
    enabled: boolean;
    providerName: string;
    issuerUrl?: string;
    clientId?: string;
    hasClientSecret: boolean;
    callbackUrl: string;
    backChannelLogoutUrl: string;
    disableInternalAuth: boolean;
    syncSignOut: boolean;
    isLocked: boolean;
    source: 'env' | 'database' | 'default';
  }> {
    const config = await this.getConfig();
    const locked = this.isLockedByEnv();

    return {
      enabled: config.enabled,
      providerName: config.providerName,
      issuerUrl: config.issuerUrl,
      clientId: config.clientId,
      hasClientSecret: !!config.clientSecret,
      callbackUrl: this.getOidcCallbackUrl(),
      backChannelLogoutUrl: this.getBackChannelLogoutUrl(),
      disableInternalAuth: config.disableInternalAuth,
      syncSignOut: config.syncSignOut,
      isLocked: locked,
      source: locked ? 'env' : 'database',
    };
  }

  /**
   * Set OIDC settings (only if not locked by env mode)
   */
  async setOidcSettings(settings: {
    enabled?: boolean;
    providerName?: string;
    issuerUrl?: string;
    clientId?: string;
    clientSecret?: string;
    disableInternalAuth?: boolean;
    syncSignOut?: boolean;
  }): Promise<void> {
    if (this.isLockedByEnv()) {
      throw coded(
        new ForbiddenException(
          'OIDC settings are locked by environment variables. Remove OIDC_ENABLED, OIDC_ISSUER_URL and OIDC_CLIENT_ID to manage from UI.',
        ),
        ErrorCode.OIDC_SETTINGS_LOCKED,
      );
    }

    // Update database settings
    if (settings.enabled !== undefined) {
      await this.setDbSetting('oidc_enabled', settings.enabled.toString());
    }
    if (settings.providerName !== undefined) {
      await this.setDbSetting('oidc_provider_name', settings.providerName);
    }
    if (settings.issuerUrl !== undefined) {
      await this.setDbSetting('oidc_issuer_url', settings.issuerUrl);
    }
    if (settings.clientId !== undefined) {
      await this.setDbSetting('oidc_client_id', settings.clientId);
    }
    if (settings.clientSecret !== undefined) {
      await this.setDbSetting('oidc_client_secret', settings.clientSecret);
    }
    if (settings.disableInternalAuth !== undefined) {
      await this.setDbSetting(
        'oidc_disable_internal_auth',
        String(settings.disableInternalAuth),
      );
    }
    if (settings.syncSignOut !== undefined) {
      await this.setDbSetting(
        'oidc_sync_sign_out',
        String(settings.syncSignOut),
      );
    }
  }

  private getBooleanEnv(
    key: string,
    defaultValue?: boolean,
  ): boolean | undefined {
    const value = this.configService.get<string>(key);
    if (value === undefined) {
      return defaultValue;
    }
    return value.toLowerCase() === 'true';
  }

  /**
   * Fetch multiple settings from database in a single query
   */
  private async getDbSettings(keys: string[]): Promise<Map<string, string>> {
    try {
      const settings = await this.prisma.settings.findMany({
        where: {
          key: {
            in: keys,
          },
        },
      });

      const settingsMap = new Map<string, string>();
      for (const setting of settings) {
        settingsMap.set(setting.key, setting.value);
      }

      return settingsMap;
    } catch (error) {
      this.logger.warn(`Failed to get DB settings:`, error);
      return new Map();
    }
  }

  private async setDbSetting(key: string, value: string): Promise<void> {
    await this.prisma.settings.upsert({
      where: { key },
      update: { value },
      create: { key, value },
    });
  }
}
