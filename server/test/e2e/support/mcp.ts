import { createHash, randomBytes } from 'crypto';
import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StreamableHTTPClientTransport } from '@modelcontextprotocol/sdk/client/streamableHttp.js';
import request from 'supertest';
import { McpSettingsService } from 'src/mcp/mcp-settings.service';
import type { Actor } from './actor';
import type { E2EApp } from './app';
import { bodyOf } from './http';

export const MCP_REDIRECT_URI = 'http://127.0.0.1/callback';

export interface OAuthTokensOnWire {
  access_token: string;
  token_type: string;
  expires_in: number;
  refresh_token: string;
  scope: string;
}

export interface ToolResult {
  text: string;
  isError: boolean;
  content: { type: string; text?: string; data?: string; mimeType?: string }[];
}

export const allowMcp = (ctx: E2EApp, isEnabled = true) =>
  ctx.get(McpSettingsService).setEnabled(isEnabled);

/** An AI app talking to the MCP endpoint through the real client library. */
export class McpApp {
  private constructor(
    private readonly client: Client,
    private readonly transport: StreamableHTTPClientTransport,
  ) {}

  static async connect(ctx: E2EApp, token: string): Promise<McpApp> {
    const transport = new StreamableHTTPClientTransport(
      new URL(`http://127.0.0.1:${ctx.address.port}/api/mcp`),
      { requestInit: { headers: { Authorization: `Bearer ${token}` } } },
    );
    const client = new Client({ name: 'e2e', version: '1.0.0' });
    await client.connect(transport);
    return new McpApp(client, transport);
  }

  get instructions(): string | undefined {
    return this.client.getInstructions();
  }

  async tools() {
    return (await this.client.listTools()).tools;
  }

  async call(name: string, args: Record<string, unknown> = {}) {
    const result = (await this.client.callTool({
      name,
      arguments: args,
    })) as { content: ToolResult['content']; isError?: boolean };
    return {
      content: result.content,
      isError: result.isError === true,
      text: result.content
        .map((part) => part.text ?? '')
        .filter(Boolean)
        .join('\n'),
    } satisfies ToolResult;
  }

  /** The text of a call that must succeed. */
  async run(name: string, args: Record<string, unknown> = {}): Promise<string> {
    const result = await this.call(name, args);
    if (result.isError) throw new Error(`${name} failed: ${result.text}`);
    return result.text;
  }

  close(): Promise<void> {
    return this.transport.close();
  }
}

export const idIn = (text: string): string => {
  const id = /\bid: ([\w-]+)/i.exec(text)?.[1];
  if (!id) throw new Error(`No id in: ${text}`);
  return id;
};

export const versionIn = (text: string): number => {
  const version = /version:? (\d+)/i.exec(text)?.[1];
  if (!version) throw new Error(`No version in: ${text}`);
  return Number(version);
};

export interface Pkce {
  verifier: string;
  challenge: string;
}

export function newPkce(): Pkce {
  const verifier = randomBytes(32).toString('base64url');
  return {
    verifier,
    challenge: createHash('sha256').update(verifier).digest('base64url'),
  };
}

export interface RegisteredApp {
  client_id: string;
  client_secret?: string;
  client_name: string;
  redirect_uris: string[];
  token_endpoint_auth_method: string;
}

export async function registerApp(
  ctx: E2EApp,
  metadata: Record<string, unknown> = {},
): Promise<RegisteredApp> {
  const res = await request(ctx.http)
    .post('/api/oauth/register')
    .send({
      client_name: 'Test App',
      redirect_uris: [MCP_REDIRECT_URI],
      ...metadata,
    })
    .expect(201);
  return bodyOf<RegisteredApp>(res);
}

export const authorizationParams = (
  app: RegisteredApp,
  pkce: Pkce,
  extra: Record<string, string> = {},
): Record<string, string> => ({
  client_id: app.client_id,
  redirect_uri: MCP_REDIRECT_URI,
  response_type: 'code',
  code_challenge: pkce.challenge,
  code_challenge_method: 'S256',
  state: 'state-1',
  ...extra,
});

/** The person presses Allow; the code the app is sent back with. */
export async function approve(
  person: Actor,
  app: RegisteredApp,
  pkce: Pkce,
  decision: Record<string, unknown> = {},
  extra: Record<string, string> = {},
): Promise<string> {
  const res = await person.http
    .post('/api/oauth/authorization')
    .send({
      ...authorizationParams(app, pkce, extra),
      isAllowed: true,
      ...decision,
    })
    .expect(200);
  const code = new URL(
    bodyOf<{ redirectTo: string }>(res).redirectTo,
  ).searchParams.get('code');
  if (!code) throw new Error('No code in the redirect');
  return code;
}

export const tokenRequest = (ctx: E2EApp, fields: Record<string, string>) =>
  request(ctx.http).post('/api/oauth/token').type('form').send(fields);

export const redeem = (
  ctx: E2EApp,
  app: RegisteredApp,
  pkce: Pkce,
  code: string,
) =>
  tokenRequest(ctx, {
    grant_type: 'authorization_code',
    client_id: app.client_id,
    code,
    redirect_uri: MCP_REDIRECT_URI,
    code_verifier: pkce.verifier,
  });

export const refresh = (
  ctx: E2EApp,
  app: RegisteredApp,
  refreshToken: string,
) =>
  tokenRequest(ctx, {
    grant_type: 'refresh_token',
    client_id: app.client_id,
    refresh_token: refreshToken,
  });

/** The whole sign-in: register, approve, trade the code for tokens. */
export async function connectApp(
  ctx: E2EApp,
  person: Actor,
  decision: Record<string, unknown> = {},
  extra: Record<string, string> = {},
): Promise<{ app: RegisteredApp; tokens: OAuthTokensOnWire }> {
  const app = await registerApp(ctx);
  const pkce = newPkce();
  const code = await approve(person, app, pkce, decision, extra);
  const tokens = bodyOf<OAuthTokensOnWire>(
    await redeem(ctx, app, pkce, code).expect(200),
  );
  return { app, tokens };
}

export async function apiTokenOf(person: Actor): Promise<string> {
  const res = await person.http.post('/api/auth/api-token/regenerate');
  return bodyOf<{ apiToken: string }>(res).apiToken;
}
