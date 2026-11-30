import { Module } from '@nestjs/common';
import { McpEnableService } from './mcp-enable.service';
import { PrismaModule } from '../prisma/prisma.module';

/** Provides the MCP enable switch so auth, admin, and mcp modules can share it. */
@Module({
  imports: [PrismaModule],
  providers: [McpEnableService],
  exports: [McpEnableService],
})
export class McpEnableModule {}
