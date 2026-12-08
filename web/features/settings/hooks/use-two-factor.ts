"use client";

import { useQuery } from "@tanstack/react-query";
import { getTwoFactorStatus } from "@/features/auth/api";
import { useOidcConfig } from "@/features/auth/hooks/use-oidc";
import { useAuthStore } from "@/features/auth/store";

export const twoFactorKeys = {
  status: ["two-factor"] as const,
};

export function useTwoFactor() {
  const user = useAuthStore((s) => s.user);
  const oidc = useOidcConfig();
  const isProviderOnly =
    !!oidc.data?.enabled && !!oidc.data?.disableInternalAuth;
  const isManagedElsewhere = user?.hasPassword === false || isProviderOnly;
  const status = useQuery({
    queryKey: twoFactorKeys.status,
    queryFn: getTwoFactorStatus,
    // Not before we know whether the provider alone signs people in.
    enabled: !!user && oidc.isFetched && !isManagedElsewhere,
  });
  return {
    status,
    isManagedElsewhere,
    providerName: oidc.data?.providerName || undefined,
    isHidden:
      !isManagedElsewhere && !!status.data && !status.data.available.totp,
  };
}
