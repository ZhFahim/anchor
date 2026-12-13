"use client";

import { useQuery } from "@tanstack/react-query";
import { getAiAppsStatus } from "../api";

export const aiAppsKeys = {
  status: ["ai-apps", "status"] as const,
  connected: ["ai-apps", "connected"] as const,
};

/** Whether this server lets AI apps connect, and the address they use. */
export function useAiApps() {
  const status = useQuery({
    queryKey: aiAppsKeys.status,
    queryFn: getAiAppsStatus,
    staleTime: 5 * 60 * 1000,
  });
  return { status, isEnabled: status.data?.isEnabled === true };
}
