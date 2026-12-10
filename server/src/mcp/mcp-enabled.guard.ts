import { CanActivate, Injectable, NotFoundException } from '@nestjs/common';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';
import { McpSettingsService } from './mcp-settings.service';

/** Answers 404 for everything that only exists while AI apps may connect. */
@Injectable()
export class McpEnabledGuard implements CanActivate {
  constructor(private readonly settings: McpSettingsService) {}

  async canActivate(): Promise<boolean> {
    if (!(await this.settings.isEnabled())) {
      throw coded(
        new NotFoundException('AI app connections are turned off'),
        ErrorCode.MCP_DISABLED,
      );
    }
    return true;
  }
}
