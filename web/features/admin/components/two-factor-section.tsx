"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { HTTPError } from "ky";
import Link from "next/link";
import { useTranslations } from "next-intl";
import { LoadFailedRow } from "@/components/ui/empty-state";
import { FormAlert } from "@/components/ui/field";
import { RadioCards } from "@/components/ui/radio-cards";
import { Skeleton } from "@/components/ui/skeleton";
import { toast } from "@/components/ui/toast";
import { linkButtonClass } from "@/features/auth/components/auth-parts";
import { providerValues } from "@/features/auth/utils/sign-in-error";
import {
  SaveStatus,
  SectionHeader,
  useSaveStatus,
} from "@/features/settings/components/settings-blocks";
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
  providerName,
}: {
  settings: TwoFactorSettings;
  providerName: string | undefined;
}) {
  const t = useTranslations();
  const { covered, total } = settings.coverage;
  const required = settings.policy !== "optional";
  const percent = total ? Math.round((covered / total) * 100) : 0;
  const missing = total - covered;
  return (
    <div className={`${cardClass} grid gap-3 p-4`}>
      <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
        <b className="font-semibold text-ui">
          {required
            ? t("adminTwoFactorCovered", { covered, total })
            : t("adminTwoFactorTurnedOn", { covered, total })}
        </b>
        {required && missing > 0 && (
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
          style={{ width: `${percent}%` }}
        />
      </div>
      <LockNote>
        {t("adminTwoFactorProviderNote", providerValues(providerName))}
      </LockNote>
    </div>
  );
}

export function TwoFactorSection() {
  const t = useTranslations();
  const queryClient = useQueryClient();
  const settingsQuery = useQuery({
    queryKey: adminKeys.twoFactor,
    queryFn: getTwoFactorSettings,
  });
  const retry = useRetry(settingsQuery.refetch);
  const oidc = useQuery({ queryKey: adminKeys.oidc, queryFn: getOidcSettings });
  const [saveState, setSaveState] = useSaveStatus();
  const settings = settingsQuery.data;

  const save = useMutation({
    mutationFn: (policy: TwoFactorPolicy) => updateTwoFactorPolicy(policy),
    onSuccess: (next) => {
      queryClient.setQueryData(adminKeys.twoFactor, next);
      setSaveState("saved");
    },
    onError: (error, policy) => {
      // A refusal (409) says why; show it where the choice is.
      if (error instanceof HTTPError && error.response.status === 409) return;
      toast.error(t("adminTwoFactorSaveFailed"), {
        retry: () => save.mutate(policy),
      });
    },
  });
  const conflict =
    save.error instanceof HTTPError && save.error.response.status === 409
      ? errorCodeOf(save.error)
      : null;

  const unavailable = !!settings && !settings.available.totp;
  const locked = !!settings?.isLocked;
  const choose = (policy: TwoFactorPolicy) => {
    if (policy === settings?.policy && !save.isPending) return;
    save.mutate(policy);
  };

  return (
    <section className="grid gap-2.5">
      <SectionHeader
        title={
          <>
            {t("settingsTwoFactor")}
            <span className="rounded-pill bg-warn px-1.5 py-px font-bold text-[10px] text-warn-foreground uppercase tracking-[.04em]">
              {t("settingsNewBadge")}
            </span>
          </>
        }
        description={t("adminTwoFactorHelp")}
        saved={<SaveStatus state={saveState} />}
      />
      {locked && <LockNote>{t("adminTwoFactorLocked")}</LockNote>}
      {unavailable && (
        <LockNote>
          {t.rich("adminTwoFactorUnavailable", {
            setting: "TOTP_ENCRYPTION_KEY",
            code: (chunks) => <code>{chunks}</code>,
          })}
        </LockNote>
      )}
      {(settingsQuery.isError && !settings) || retry.isRetrying ? (
        <LoadFailedRow
          message={t("adminTwoFactorLoadFailed")}
          onRetry={retry.retry}
          isRetrying={retry.isRetrying}
        />
      ) : !settings ? (
        <Skeleton className="h-52 w-full rounded-xl" />
      ) : (
        <>
          <RadioCards
            aria-label={t("adminTwoFactorWho")}
            value={
              save.isPending && save.variables
                ? save.variables
                : settings.policy
            }
            onValueChange={choose}
            className="grid-cols-1"
            options={[
              {
                value: "optional",
                label: t("adminTwoFactorOptional"),
                description: t("adminTwoFactorOptionalHelp"),
                disabled: locked,
              },
              {
                value: "admins",
                label: t("adminTwoFactorAdmins"),
                description: t("adminTwoFactorAdminsHelp"),
                disabled: locked || unavailable,
              },
              {
                value: "everyone",
                label: t("adminTwoFactorEveryone"),
                description: t("adminTwoFactorEveryoneHelp"),
                disabled: locked || unavailable,
              },
            ]}
          />
          {conflict && (
            <FormAlert
              action={
                conflict === "TWO_FACTOR_OWN_SETUP_FIRST" ? (
                  <Link
                    href="/settings"
                    className={`${linkButtonClass} whitespace-nowrap self-center`}
                  >
                    {t("adminTwoFactorOpenSettings")}
                  </Link>
                ) : undefined
              }
            >
              {conflict === "TWO_FACTOR_OWN_SETUP_FIRST"
                ? t("adminTwoFactorOwnFirst")
                : conflict === "TWO_FACTOR_UNAVAILABLE"
                  ? t("adminTwoFactorUnavailableShort")
                  : t("adminTwoFactorSaveFailed")}
            </FormAlert>
          )}
          {settings.coverage.total > 0 && (
            <Coverage
              settings={settings}
              providerName={oidc.data?.providerName || undefined}
            />
          )}
        </>
      )}
    </section>
  );
}
