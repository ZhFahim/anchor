"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Shield, ShieldUser, Users } from "lucide-react";
import Link from "next/link";
import { useTranslations } from "next-intl";
import { LoadFailedRow } from "@/components/ui/empty-state";
import { RadioCards } from "@/components/ui/radio-cards";
import { Skeleton } from "@/components/ui/skeleton";
import { toast } from "@/components/ui/toast";
import { linkButtonClass } from "@/features/auth/components/auth-parts";
import { useAuthStore } from "@/features/auth/store";
import { providerValues } from "@/features/auth/utils/sign-in-error";
import {
  SaveStatus,
  SectionHeader,
  useSaveStatus,
} from "@/features/settings/components/settings-blocks";
import {
  twoFactorKeys,
  useTwoFactor,
} from "@/features/settings/hooks/use-two-factor";
import { errorCodeOf } from "@/lib/api/error-code";
import { useRetry } from "@/lib/hooks/use-retry";
import {
  getOidcSettings,
  getTwoFactorSettings,
  updateTwoFactorPolicy,
} from "../api";
import { adminKeys } from "../queries";
import type { TwoFactorPolicy, TwoFactorSettings } from "../types";
import { cardClass, LockNote } from "./admin-parts";

function Coverage({
  settings,
  provider,
}: {
  settings: TwoFactorSettings;
  /** Set when people can also sign in with a provider. */
  provider: { name: string | undefined } | null;
}) {
  const t = useTranslations();
  const { covered, total } = settings.coverage;
  const missing = total - covered;
  return (
    <div className={`${cardClass} grid gap-3 p-4`}>
      <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
        <b className="font-semibold text-ui">
          {t("adminTwoFactorTurnedOn", { covered, total })}
        </b>
        {settings.policy !== "optional" && missing > 0 && (
          <span className="text-meta text-muted-foreground">
            {t("adminTwoFactorMissing", { count: missing })}
          </span>
        )}
      </div>
      <div
        role="progressbar"
        aria-label={t("adminTwoFactorProgress")}
        aria-valuemin={0}
        aria-valuemax={total}
        aria-valuenow={covered}
        className="h-2 overflow-hidden rounded-pill bg-muted"
      >
        <div
          className="h-full rounded-pill bg-added transition-[width] duration-(--duration-move)"
          style={{ width: `${total ? (covered / total) * 100 : 0}%` }}
        />
      </div>
      {provider && (
        <p className="m-0 text-meta text-muted-foreground">
          {t("adminTwoFactorProviderNote", providerValues(provider.name))}
        </p>
      )}
    </div>
  );
}

export function TwoFactorSection() {
  const t = useTranslations();
  const queryClient = useQueryClient();
  const settingsQuery = useQuery({
    queryKey: adminKeys.twoFactor,
    queryFn: getTwoFactorSettings,
    refetchOnMount: "always",
  });
  const retry = useRetry(settingsQuery.refetch);
  const oidc = useQuery({ queryKey: adminKeys.oidc, queryFn: getOidcSettings });
  const me = useAuthStore((state) => state.user);
  const own = useTwoFactor().status.data;
  const [saveState, setSaveState] = useSaveStatus();
  const settings = settingsQuery.data;

  const save = useMutation({
    mutationFn: (policy: TwoFactorPolicy) => updateTwoFactorPolicy(policy),
    onMutate: (policy) => {
      const before = queryClient.getQueryData(adminKeys.twoFactor);
      queryClient.setQueryData(
        adminKeys.twoFactor,
        (prev: TwoFactorSettings | undefined) =>
          prev ? { ...prev, policy } : prev,
      );
      return { before };
    },
    onSuccess: (next) => {
      queryClient.setQueryData(adminKeys.twoFactor, next);
      void queryClient.invalidateQueries({ queryKey: adminKeys.users });
      void queryClient.invalidateQueries({ queryKey: twoFactorKeys.status });
      setSaveState("saved");
    },
    onError: (error, policy, context) => {
      queryClient.setQueryData(adminKeys.twoFactor, context?.before);
      if (errorCodeOf(error) === "TWO_FACTOR_OWN_SETUP_FIRST") {
        toast.error(t("adminTwoFactorOwnFirst"));
        void queryClient.invalidateQueries({ queryKey: twoFactorKeys.status });
        return;
      }
      toast.error(t("adminTwoFactorSaveFailed"), {
        retry: () => save.mutate(policy),
      });
    },
  });

  const isUnavailable = !!settings && !settings.available.totp;
  const mustSetUpFirst =
    !!me?.hasPassword && !!own && !own.totp.enabled && !isUnavailable;
  const isOwnUnknown = !!me?.hasPassword && !own;
  const cannotRequire = isUnavailable || mustSetUpFirst || isOwnUnknown;

  return (
    <section className="grid gap-2.5">
      <SectionHeader
        title={t("settingsTwoFactor")}
        description={t("adminTwoFactorHelp")}
        saved={<SaveStatus state={saveState} />}
      />
      {isUnavailable && (
        <LockNote>
          {t.rich("adminTwoFactorUnavailable", {
            setting: "TOTP_ENCRYPTION_KEY",
            code: (chunks) => <code>{chunks}</code>,
          })}
        </LockNote>
      )}
      {mustSetUpFirst && settings?.policy === "optional" && (
        <LockNote>
          {t("adminTwoFactorOwnFirst")}{" "}
          <Link href="/settings#set-two-factor" className={linkButtonClass}>
            {t("adminTwoFactorOpenSettings")}
          </Link>
        </LockNote>
      )}
      {(settingsQuery.isError && !settings) || retry.isRetrying ? (
        <LoadFailedRow
          message={t("adminTwoFactorLoadFailed")}
          onRetry={retry.retry}
          isRetrying={retry.isRetrying}
        />
      ) : !settings ? (
        <Skeleton className="h-22 w-full rounded-xl" />
      ) : (
        <>
          <RadioCards
            aria-label={t("adminTwoFactorWho")}
            value={settings.policy}
            onValueChange={(policy) => save.mutate(policy)}
            className="grid-cols-3 max-md:grid-cols-1"
            options={[
              {
                value: "optional",
                label: t("adminTwoFactorOptional"),
                icon: <Shield />,
                description: t("adminTwoFactorOptionalHelp"),
              },
              {
                value: "admins",
                label: t("adminTwoFactorAdmins"),
                icon: <ShieldUser />,
                description: t("adminTwoFactorAdminsHelp"),
                disabled: cannotRequire,
              },
              {
                value: "everyone",
                label: t("adminTwoFactorEveryone"),
                icon: <Users />,
                description: t("adminTwoFactorEveryoneHelp"),
                disabled: cannotRequire,
              },
            ]}
          />
          {settings.coverage.total > 0 && !isUnavailable && (
            <Coverage
              settings={settings}
              provider={
                oidc.data?.enabled
                  ? { name: oidc.data.providerName || undefined }
                  : null
              }
            />
          )}
        </>
      )}
    </section>
  );
}
