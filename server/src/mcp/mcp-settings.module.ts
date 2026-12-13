import { Module } from '@nestjs/common';
import { PrismaModule } from '../prisma/prisma.module';
import { McpEnabledGuard } from './mcp-enabled.guard';
import { McpSettingsService } from './mcp-settings.service';

@Module({
  imports: [PrismaModule],
  providers: [McpSettingsService, McpEnabledGuard],
  exports: [McpSettingsService, McpEnabledGuard],
})
export class McpSettingsModule {}
