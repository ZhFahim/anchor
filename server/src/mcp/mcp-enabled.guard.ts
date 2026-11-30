import { CanActivate, Injectable, NotFoundException } from '@nestjs/common';
import { McpEnableService } from './mcp-enable.service';

/**
 * Gates endpoints that exist only to serve the MCP feature. When MCP is
 * disabled they 404, so unauthenticated callers cannot, for example, register
 * OAuth clients against a feature that is switched off.
 */
@Injectable()
export class McpEnabledGuard implements CanActivate {
  constructor(private readonly mcpEnable: McpEnableService) {}

  async canActivate(): Promise<boolean> {
    if (!(await this.mcpEnable.isEnabled())) {
      throw new NotFoundException('MCP is not enabled');
    }
    return true;
  }
}
