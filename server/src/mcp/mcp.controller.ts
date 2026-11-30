import {
  CanActivate,
  Controller,
  ExecutionContext,
  Inject,
  Injectable,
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
import { OAuthKeysService } from '../auth/oauth/oauth-keys.service';
import { PrismaService } from '../prisma/prisma.service';
import { NotesService } from '../notes/services/notes.service';
import { NoteHistoryService } from '../notes/services/note-history.service';
import { NoteAttachmentsService } from '../notes/services/note-attachments.service';
import { TagsService } from '../tags/tags.service';
import { mcpAuthStorage } from './mcp-auth.context';
import type { McpUserContext } from './mcp-auth.context';
import { createMcpServer } from './mcp-server.factory';
import { McpAuditService } from './mcp-audit.service';
import { McpEnableService } from './mcp-enable.service';
import { AppConfig } from '../config/configuration';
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

export const isMcpEnabled = (v: string | undefined): boolean => v === 'true';

const bearerToken = ExtractJwt.fromAuthHeaderAsBearerToken();

/**
 * MCP transport guard: authenticates the bearer session JWT, API token, or
 * OAuth 2.1 access token and loads the per-request MCP auth context so tools
 * resolve the current user. On failure it advertises the authorization server
 * via `WWW-Authenticate` (RFC 9728 resource-metadata pointer), so conformant
 * MCP clients can discover and perform the OAuth flow.
 */
@Injectable()
export class McpAuthGuard implements CanActivate {
  constructor(
    private readonly tokenResolver: TokenResolverService,
    private readonly oauthKeys: OAuthKeysService,
    private readonly prisma: PrismaService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest<Request>();
    const res = context.switchToHttp().getResponse<Response>();
    const token = bearerToken(req);
    const challenge = `Bearer resource_metadata="${this.appConfig.appUrl}/.well-known/oauth-protected-resource"`;

    if (!token) {
      res.setHeader('WWW-Authenticate', challenge);
      throw new UnauthorizedException('Missing authentication token');
    }

    // 1. Session JWT or static API token (PAT).
    const user = await this.tokenResolver.resolveUser(token);
    if (user) {
      if (user.status !== UserStatus.active) {
        throw new UnauthorizedException('Account pending approval');
      }
      (req as unknown as { mcpUser: unknown }).mcpUser = {
        userId: user.id,
        authMethod: user.authMethod,
        // The PAT scope only applies to API-token auth; a session JWT is always
        // full-access (matching AuthGuard's behaviour for the rest of the API).
        scope:
          user.authMethod === 'apiToken' ? user.apiTokenScope : 'readWrite',
      } satisfies McpUserContext;
      return true;
    }

    // 2. OAuth 2.1 access token (RS256, scope-bound).
    const oauth = await this.oauthKeys.verifyAccessToken(token);
    if (oauth) {
      const dbUser = await this.prisma.user.findUnique({
        where: { id: oauth.sub },
        select: { status: true },
      });
      if (!dbUser || dbUser.status !== UserStatus.active) {
        throw new UnauthorizedException('Account pending approval');
      }
      (req as unknown as { mcpUser: unknown }).mcpUser = {
        userId: oauth.sub,
        authMethod: 'oauth',
        scope: oauth.scope === 'read-write' ? 'readWrite' : 'readOnly',
      } satisfies McpUserContext;
      return true;
    }

    res.setHeader('WWW-Authenticate', challenge);
    throw new UnauthorizedException('Invalid authentication token');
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
    private readonly mcpEnable: McpEnableService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  @Post()
  async handle(@Req() req: Request, @Res() res: Response): Promise<void> {
    const enabled = await this.mcpEnable.isEnabled();
    if (!enabled) {
      res.status(404).json({ message: 'MCP is not enabled' });
      return;
    }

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
        baseUrl: this.appConfig.appUrl,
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
