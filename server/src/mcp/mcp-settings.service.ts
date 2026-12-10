import { ForbiddenException, Inject, Injectable } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';
import { McpConfig } from '../config/configuration';
import { PrismaService } from '../prisma/prisma.service';

const SETTING_KEY = 'mcp_enabled';

/** Whether AI apps may connect: MCP_ENABLED, then the admin's choice, then off. */
@Injectable()
export class McpSettingsService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(McpConfig.KEY)
    private readonly mcpConfig: ConfigType<typeof McpConfig>,
  ) {}

  get isLocked(): boolean {
    return this.mcpConfig.enabled !== undefined;
  }

  async isEnabled(): Promise<boolean> {
    if (this.mcpConfig.enabled !== undefined) return this.mcpConfig.enabled;
    const setting = await this.prisma.settings.findUnique({
      where: { key: SETTING_KEY },
    });
    return setting?.value === 'true';
  }

  async getSettings() {
    return { enabled: await this.isEnabled(), isLocked: this.isLocked };
  }

  async setEnabled(enabled: boolean) {
    if (this.isLocked) {
      throw coded(
        new ForbiddenException('This is set by MCP_ENABLED on the server'),
        ErrorCode.MCP_SETTING_LOCKED,
      );
    }
    await this.prisma.settings.upsert({
      where: { key: SETTING_KEY },
      update: { value: String(enabled) },
      create: { key: SETTING_KEY, value: String(enabled) },
    });
    return this.getSettings();
  }
}
