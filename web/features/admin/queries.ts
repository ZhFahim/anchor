export const adminKeys = {
  stats: ["admin", "stats"] as const,
  serverVersion: ["admin", "server-version"] as const,
  users: ["admin", "users"] as const,
  pendingUsers: ["admin", "users", "pending"] as const,
  activeUsers: (search: string, limit: number) =>
    ["admin", "users", "active", search, limit] as const,
  registration: ["admin", "settings", "registration"] as const,
  oidc: ["admin", "settings", "oidc"] as const,
  aiApps: ["admin", "settings", "ai-apps"] as const,
  twoFactor: ["admin", "settings", "two-factor"] as const,
};
