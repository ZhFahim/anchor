import {
  Controller,
  Delete,
  Get,
  Header,
  HttpCode,
  HttpStatus,
  Inject,
  Post,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { StreamableHTTPServerTransport } from '@modelcontextprotocol/sdk/server/streamableHttp.js';
import type { Response } from 'express';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { readAppVersion } from '../common/utils/app-version.util';
import { AppConfig } from '../config/configuration';
import { NoteAttachmentsService } from '../notes/services/note-attachments.service';
import { NoteHistoryService } from '../notes/services/note-history.service';
import { NotesService } from '../notes/services/notes.service';
import { TagsService } from '../tags/tags.service';
import { McpAuthGuard, type McpRequest } from './mcp-auth.guard';
import { McpEnabledGuard } from './mcp-enabled.guard';
import { createMcpServer } from './mcp-server';
import { McpSettingsService } from './mcp-settings.service';
import { MCP_PATH } from './mcp.constants';
import { NoteSearchService } from './note-search.service';

const METHOD_NOT_ALLOWED = {
  jsonrpc: '2.0',
  error: { code: -32000, message: 'Method not allowed' },
  id: null,
};

@Controller(MCP_PATH.slice(1))
export class McpController {
  constructor(
    private readonly notes: NotesService,
    private readonly history: NoteHistoryService,
    private readonly attachments: NoteAttachmentsService,
    private readonly tags: TagsService,
    private readonly search: NoteSearchService,
    private readonly settings: McpSettingsService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  /** What the Settings page shows: whether AI apps may connect, and where. */
  @Get('status')
  @UseGuards(JwtAuthGuard)
  async status() {
    return {
      isEnabled: await this.settings.isEnabled(),
      url: `${this.appConfig.appUrl}${MCP_PATH}`,
    };
  }

  /**
   * The MCP endpoint (Streamable HTTP). Every request stands alone and gets a
   * plain JSON answer: no sessions and no open streams, which also keeps it
   * working behind the web app's proxy.
   */
  @Post()
  @UseGuards(McpEnabledGuard, McpAuthGuard)
  async handle(@Req() request: McpRequest, @Res() response: Response) {
    const server = createMcpServer(
      request.mcpUser!,
      {
        notes: this.notes,
        history: this.history,
        attachments: this.attachments,
        tags: this.tags,
        search: this.search,
      },
      readAppVersion() ?? '0.0.0',
    );
    const transport = new StreamableHTTPServerTransport({
      sessionIdGenerator: undefined,
      enableJsonResponse: true,
    });
    response.on('close', () => {
      void transport.close();
      void server.close();
    });
    await server.connect(transport);
    await transport.handleRequest(request, response, request.body);
  }

  // Apps try these for a server-sent stream and for ending a session; the
  // answer the protocol asks for when there is neither is 405.
  @Get()
  @UseGuards(McpEnabledGuard, McpAuthGuard)
  @HttpCode(HttpStatus.METHOD_NOT_ALLOWED)
  @Header('Allow', 'POST')
  noStream() {
    return METHOD_NOT_ALLOWED;
  }

  @Delete()
  @UseGuards(McpEnabledGuard, McpAuthGuard)
  @HttpCode(HttpStatus.METHOD_NOT_ALLOWED)
  @Header('Allow', 'POST')
  noSession() {
    return METHOD_NOT_ALLOWED;
  }
}
