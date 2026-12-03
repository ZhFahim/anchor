import { afterEach, describe, it, expect, vi } from 'vitest';
import { McpEnableService } from './mcp-enable.service';

type PrismaLike = {
  settings: {
    findUnique: ReturnType<typeof vi.fn>;
  };
};

describe('McpEnableService', () => {
  let prisma: PrismaLike;
  let service: McpEnableService;

  const build = (envEnabled: string | undefined) => {
    prisma = {
      settings: { findUnique: vi.fn().mockResolvedValue(null) },
    };
    service = new McpEnableService(
      { settings: prisma.settings } as never,
      { enabled: envEnabled === 'true' } as never,
    );
  };

  afterEach(() => {
    vi.unstubAllEnvs();
  });

  it('is disabled by default (no env, no DB setting)', async () => {
    vi.stubEnv('MCP_ENABLED', '');
    build(undefined);
    await expect(service.isEnabled()).resolves.toBe(false);
  });

  it('follows the MCP_ENABLED env var when set', async () => {
    vi.stubEnv('MCP_ENABLED', 'true');
    build('true');
    await expect(service.isEnabled()).resolves.toBe(true);
  });

  it('falls back to the DB setting when no env var is set', async () => {
    vi.stubEnv('MCP_ENABLED', '');
    build(undefined);
    prisma.settings.findUnique.mockResolvedValue({
      key: 'mcp_enabled',
      value: 'true',
    });
    await expect(service.isEnabled()).resolves.toBe(true);
  });

  it('env var overrides the DB setting', async () => {
    vi.stubEnv('MCP_ENABLED', 'false');
    build('false');
    prisma.settings.findUnique.mockResolvedValue({
      key: 'mcp_enabled',
      value: 'true',
    });
    await expect(service.isEnabled()).resolves.toBe(false);
  });
});
