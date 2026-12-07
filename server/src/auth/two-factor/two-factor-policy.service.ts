import { ConflictException, Injectable } from '@nestjs/common';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import { PrismaService } from '../../prisma/prisma.service';
import { OidcConfigService } from '../oidc/oidc-config.service';
import { TwoFactorCryptoService } from './two-factor-crypto.service';
import {
  TWO_FACTOR_POLICIES,
  TWO_FACTOR_POLICY_SETTING_KEY,
  type TwoFactorPolicy,
} from './two-factor.constants';

export interface Capabilities {
  totp: boolean;
}

@Injectable()
export class TwoFactorPolicyService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly crypto: TwoFactorCryptoService,
    private readonly oidcConfig: OidcConfigService,
  ) {}

  async capabilities(): Promise<Capabilities> {
    const { disableInternalAuth } = await this.oidcConfig.getPublicConfig();
    return { totp: !disableInternalAuth && this.crypto.isAvailable };
  }

  async chosen(): Promise<TwoFactorPolicy> {
    const row = await this.prisma.settings.findUnique({
      where: { key: TWO_FACTOR_POLICY_SETTING_KEY },
    });
    const value = row?.value as TwoFactorPolicy | undefined;
    return value && TWO_FACTOR_POLICIES.includes(value) ? value : 'optional';
  }

  /** The policy in force: optional while the server can't offer a factor. */
  async effective(): Promise<TwoFactorPolicy> {
    const { totp } = await this.capabilities();
    return totp ? this.chosen() : 'optional';
  }

  /** Accounts that sign in only through a provider are left to the provider. */
  async appliesTo(user: {
    isAdmin: boolean;
    hasPassword: boolean;
  }): Promise<boolean> {
    if (!user.hasPassword) return false;
    const policy = await this.effective();
    return policy === 'everyone' || (policy === 'admins' && user.isAdmin);
  }

  async settings() {
    const [policy, available, coverage] = await Promise.all([
      this.chosen(),
      this.capabilities(),
      this.coverage(),
    ]);
    return { policy, available, coverage };
  }

  async set(policy: TwoFactorPolicy, actingUserId: string) {
    if (policy !== 'optional') {
      const { totp } = await this.capabilities();
      if (!totp) {
        throw coded(
          new ConflictException('Two-factor is not available on this server'),
          ErrorCode.TWO_FACTOR_UNAVAILABLE,
        );
      }
      const admin = await this.prisma.user.findUnique({
        where: { id: actingUserId },
        select: { password: true, totpEnabledAt: true },
      });
      if (admin?.password && !admin.totpEnabledAt) {
        throw coded(
          new ConflictException('Set up two-factor for your own account first'),
          ErrorCode.TWO_FACTOR_OWN_SETUP_FIRST,
        );
      }
    }
    await this.prisma.settings.upsert({
      where: { key: TWO_FACTOR_POLICY_SETTING_KEY },
      update: { value: policy },
      create: { key: TWO_FACTOR_POLICY_SETTING_KEY, value: policy },
    });
    return this.settings();
  }

  private async coverage() {
    const withPassword = {
      status: 'active' as const,
      password: { not: null },
    };
    const [total, covered] = await Promise.all([
      this.prisma.user.count({ where: withPassword }),
      this.prisma.user.count({
        where: { ...withPassword, totpEnabledAt: { not: null } },
      }),
    ]);
    return { covered, total };
  }
}
