import {
  CanActivate,
  Controller,
  ExecutionContext,
  Inject,
  Injectable,
  NotFoundException,
  Post,
  Req,
  Res,
  UnauthorizedException,
  UseGuards,
} from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import type { Request, Response } from 'express';
import { StreamableHTTPServerTransport } from '@modelcontextprotocol/sdk/server/streamableHttp.js';
import { ExtractJwt } from 'passport-jwt';
import { TokenResolverService } from '../auth/token-resolver.service';
import { NotesService } from '../notes/services/notes.service';
import { NoteHistoryService } from '../notes/services/note-history.service';
import { NoteAttachmentsService } from '../notes/services/note-attachments.service';
import { TagsService } from '../tags/tags.service';
import { mcpAuthStorage } from './mcp-auth.context';
import type { McpUserContext } from './mcp-auth.context';
import { createMcpServer } from './mcp-server.factory';
import { McpAuditService } from './mcp-audit.service';
import { McpEnableService } from './mcp-enable.service';
import { AppConfig, McpConfig } from '../config/configuration';
import { UserStatus } from '../generated/prisma/enums';

export const parseToolsParam = (
  raw: string | undefined | null,
): string[] | undefined => {
  if (!raw) return undefined;
  const names = raw
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  return names.length ? [...new Set(names)] : undefined;
};

const bearerToken = ExtractJwt.fromAuthHeaderAsBearerToken();

/**
 * MCP transport guard: gates on the MCP enable switch first (404 when
 * disabled, before any auth), then authenticates the bearer session JWT, API
 * token, or OAuth 2.1 access token and loads the per-request MCP auth context.
 * On auth failure it advertises the authorization server via `WWW-Authenticate`
 * (RFC 9728 resource-metadata pointer).
 */
@Injectable()
export class McpAuthGuard implements CanActivate {
  constructor(
    private readonly tokenResolver: TokenResolverService,
    private readonly mcpEnable: McpEnableService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
    @Inject(McpConfig.KEY)
    private readonly mcpConfig: ConfigType<typeof McpConfig>,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest<Request>();
    const res = context.switchToHttp().getResponse<Response>();

    // Disabled → 404, without leaking auth state.
    if (!(await this.mcpEnable.isEnabled())) {
      throw new NotFoundException('MCP is not enabled');
    }

    const token = bearerToken(req);
    const publicUrl = this.mcpConfig.publicUrl ?? this.appConfig.appUrl;
    const challenge = `Bearer resource_metadata="${publicUrl}/.well-known/oauth-protected-resource"`;

    if (!token) {
      res.setHeader('WWW-Authenticate', challenge);
      throw new UnauthorizedException('Missing authentication token');
    }

    const user = await this.tokenResolver.resolveUser(token);
    if (!user) {
      res.setHeader('WWW-Authenticate', challenge);
      throw new UnauthorizedException('Invalid authentication token');
    }
    if (user.status !== UserStatus.active) {
      throw new UnauthorizedException('Account pending approval');
    }

    (req as unknown as { mcpUser: unknown }).mcpUser = {
      userId: user.id,
      authMethod: user.authMethod,
      // A session JWT is always full-access; PAT and OAuth tokens carry a scope.
      scope: user.authMethod === 'jwt' ? 'readWrite' : user.apiTokenScope,
    } satisfies McpUserContext;
    return true;
  }
}

@Controller('mcp')
@UseGuards(McpAuthGuard)
export class McpController {
  constructor(
    private readonly notes: NotesService,
    private readonly history: NoteHistoryService,
    private readonly attachments: NoteAttachmentsService,
    private readonly tags: TagsService,
    private readonly audit: McpAuditService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
    @Inject(McpConfig.KEY)
    private readonly mcpConfig: ConfigType<typeof McpConfig>,
  ) {}

  @Post()
  async handle(@Req() req: Request, @Res() res: Response): Promise<void> {
    const user = (req as unknown as { mcpUser: McpUserContext }).mcpUser;
    if (!user) {
      res.status(401).json({ message: 'Unauthorized' });
      return;
    }

    const tools = parseToolsParam(
      Array.isArray(req.query.tools)
        ? undefined
        : (req.query.tools as string | undefined),
    );

    // App-only tools/resources are advertised on every session and hidden from
    // the model via `_meta.ui.visibility: ['app']`; the iframe calls them. No
    // separate `?app=1` transport is needed (which previously leaked the tool
    // to the LLM).
    const server = createMcpServer(
      {
        notes: this.notes,
        history: this.history,
        attachments: this.attachments,
        tags: this.tags,
        baseUrl: this.mcpConfig.publicUrl ?? this.appConfig.appUrl,
        internalBaseUrl: this.appConfig.appUrl,
      },
      tools,
      (rec) => this.audit.record(rec),
    );

    const transport = new StreamableHTTPServerTransport({
      sessionIdGenerator: undefined,
      enableJsonResponse: true,
    });

    res.on('close', () => {
      void transport.close();
    });

    await mcpAuthStorage.run(user, async () => {
      await server.connect(transport);
      await transport.handleRequest(req, res, req.body);
    });
  }
}
