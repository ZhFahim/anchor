"use client";

import { useEffect } from "react";
import { registerWebMcpTools } from "../index";

/**
 * Registers Anchor's WebMCP tools with the browser's `document.modelContext`
 * once, when the authenticated app shell mounts, and unregisters them on
 * unmount (logout / navigation away). No-ops when WebMCP is unavailable.
 */
export function useWebMcp(): void {
  useEffect(() => {
    if (typeof document === "undefined") return;
    return registerWebMcpTools();
  }, []);
}
