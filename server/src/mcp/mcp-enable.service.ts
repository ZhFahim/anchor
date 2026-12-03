import { Inject, Injectable } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { PrismaService } from '../prisma/prisma.service';
import { McpConfig } from '../config/configuration';

/**
 * Resolves whether the MCP transport is enabled, with a 3-way priority:
 *  1. `MCP_ENABLED` env var (kill switch / hard gate) — always wins.
 *  2. `mcp_enabled` row in the Settings table (admin toggle).
 *  3. default: off.
 * Mirrors the SettingsService registration-mode pattern (env > DB > default).
 */
@Injectable()
export class McpEnableService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(McpConfig.KEY)
    private readonly mcpConfig: ConfigType<typeof McpConfig>,
  ) {}

  async isEnabled(): Promise<boolean> {
    // 1. Environment kill switch.
    const rawEnv = process.env.MCP_ENABLED;
    if (rawEnv !== undefined && rawEnv !== '') {
      return this.mcpConfig.enabled;
    }

    // 2. DB admin toggle.
    const setting = await this.prisma.settings.findUnique({
      where: { key: 'mcp_enabled' },
    });
    if (setting) {
      return setting.value === 'true';
    }

    // 3. Default off.
    return false;
  }

  /** True when `MCP_ENABLED` pins the state, overriding the admin toggle. */
  isEnvLocked(): boolean {
    const rawEnv = process.env.MCP_ENABLED;
    return rawEnv !== undefined && rawEnv !== '';
  }

  async setEnabled(enabled: boolean): Promise<void> {
    await this.prisma.settings.upsert({
      where: { key: 'mcp_enabled' },
      update: { value: String(enabled) },
      create: { key: 'mcp_enabled', value: String(enabled) },
    });
  }
}
