"use client";

import { useWebMcp } from "./hooks/use-webmcp";

/**
 * Registers Anchor's WebMCP tools once, when mounted. Place this inside the
 * authenticated app shell (under `AuthGuard`) so tools are only registered for
 * signed-in users, and unregistered on logout/unmount.
 */
export function WebMcpRegistrar() {
  useWebMcp();
  return null;
}
