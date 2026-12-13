import { registerAs } from '@nestjs/config';
import * as path from 'path';

const DEFAULT_DATA_DIR = '/data';
const DEFAULT_APP_URL = 'http://localhost:3000';
const DEFAULT_PORT = 3001;

export const AppConfig = registerAs('app', () => ({
  port: parseInt(process.env.PORT ?? String(DEFAULT_PORT), 10),
  appUrl: (process.env.APP_URL?.trim() || DEFAULT_APP_URL).replace(/\/+$/, ''),
  corsOrigins:
    process.env.CORS_ORIGINS?.split(',')
      .map((origin) => origin.trim())
      .filter(Boolean) ?? [],
}));

export const DatabaseConfig = registerAs('database', () => ({
  url: process.env.DATABASE_URL,
}));

export const AuthConfig = registerAs('auth', () => ({
  jwtSecret: process.env.JWT_SECRET as string,
  // 32 random bytes, base64. Without it TOTP is switched off.
  totpEncryptionKey: process.env.TOTP_ENCRYPTION_KEY?.trim() || undefined,
}));

export const StorageConfig = registerAs('storage', () => {
  const root = process.env.DATA_DIR?.trim() || DEFAULT_DATA_DIR;
  const uploadsDir = path.join(root, 'uploads');
  return {
    root,
    uploadsDir,
    profilesDir: path.join(uploadsDir, 'profiles'),
    attachmentsDir: path.join(uploadsDir, 'attachments'),
  };
});

/** `enabled` is undefined when MCP_ENABLED is unset, which leaves the choice to the admin. */
export const McpConfig = registerAs('mcp', () => {
  const enabled = process.env.MCP_ENABLED?.trim().toLowerCase();
  return {
    enabled: enabled ? enabled === 'true' : undefined,
  };
});

export const configurations = [
  AppConfig,
  DatabaseConfig,
  AuthConfig,
  StorageConfig,
  McpConfig,
];
