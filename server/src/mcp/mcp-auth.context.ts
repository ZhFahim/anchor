import { AsyncLocalStorage } from 'async_hooks';

export type McpAuthMethod = 'jwt' | 'apiToken' | 'oauth';

export interface McpUserContext {
  userId: string;
  authMethod: McpAuthMethod;
  scope: 'readOnly' | 'readWrite';
}

export const mcpAuthStorage = new AsyncLocalStorage<McpUserContext>();

/** Reads the authenticated user for the current tool invocation. */
export const getMcpUser = (): McpUserContext | undefined =>
  mcpAuthStorage.getStore();
