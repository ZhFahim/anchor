"use client";

import { useQueryClient } from "@tanstack/react-query";
import { KeyRound, ShieldCheck, Smartphone } from "lucide-react";
import { useLocale, useTranslations } from "next-intl";
import * as React from "react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { LoadFailedRow } from "@/components/ui/empty-state";
import { FormAlert } from "@/components/ui/field";
import { Skeleton } from "@/components/ui/skeleton";
import { toast } from "@/components/ui/toast";
import {
  disableTotp,
  enableTotp,
  regenerateRecoveryCodes,
  setupTotp,
} from "@/features/auth/api";
import { RecoveryCodesDialog } from "@/features/auth/components/recovery-codes-dialog";
import { TotpSetupDialog } from "@/features/auth/components/totp-setup-dialog";
import { setAccessToken, setRefreshToken } from "@/features/auth/store";
import type { TotpSetup } from "@/features/auth/types";
import { lastUsedLabel } from "@/features/auth/utils/two-factor";
import { useRetry } from "@/lib/hooks/use-retry";
import { cn } from "@/lib/utils";
import { securityKeys, useSecurity } from "../hooks/use-security";
import { CodeConfirmDialog } from "./security-dialogs";
import { Row, RowText, Section } from "./settings-blocks";

function IconTile({
  children,
  tone,
}: {
  children: React.ReactNode;
  tone?: "ok";
}) {
  return (
    <span
      aria-hidden
      className={cn(
        "grid size-9.5 flex-none place-items-center rounded-lg bg-muted text-muted-foreground [&_svg]:size-4.5",
        tone === "ok" &&
          "bg-[color-mix(in_srgb,var(--added)_14%,var(--card))] text-added-ink",
      )}
    >
      {children}
    </span>
  );
}

const dayOf = (iso: string, locale: string) =>
  new Intl.DateTimeFormat(locale, {
    month: "short",
    day: "numeric",
    year: "numeric",
  }).format(new Date(iso));

type TotpDialog = "setup" | "replace" | "disable" | "codes" | null;

/** Settings → Security: the authenticator app and its recovery codes. */
export function SecuritySection() {
  const t = useTranslations();
  const { status, isManagedElsewhere, providerName, isHidden } = useSecurity();
  const statusRetry = useRetry(status.refetch);

  if (isManagedElsewhere)
    return (
      <Section id="security" title={t("settingsTwoFactor")}>
        <Row>
          <RowText
            title={t("settingsTwoFactorManagedBy", { provider: providerName })}
            text={t("settingsTwoFactorManagedText")}
          />
        </Row>
      </Section>
    );
  if (isHidden) return null;

  if (status.isError || statusRetry.isRetrying)
    return (
      <Section id="security" title={t("settingsTwoFactor")}>
        <Row>
          <LoadFailedRow
            className="flex-1"
            message={t("settingsTwoFactorLoadFailed")}
            onRetry={statusRetry.retry}
            isRetrying={statusRetry.isRetrying}
          />
        </Row>
      </Section>
    );
  if (!status.data)
    return (
      <Section id="security" title={t("settingsTwoFactor")}>
        <Row className="gap-3.5" aria-busy="true">
          <Skeleton className="size-9.5 flex-none rounded-lg" />
          <span className="grid flex-1 gap-2">
            <Skeleton className="h-3.5 w-1/3" />
            <Skeleton className="h-3 w-2/3" />
          </span>
        </Row>
      </Section>
    );

  return <SecurityBody />;
}

function SecurityBody() {
  const t = useTranslations();
  const locale = useLocale();
  const { status } = useSecurity();
  const data = status.data;
  const queryClient = useQueryClient();
  const [setup, setSetup] = React.useState<TotpSetup | null>(null);
  const [dialog, setDialog] = React.useState<TotpDialog>(null);
  const [codes, setCodes] = React.useState<{
    list: string[];
    intro: string;
    step?: string;
  } | null>(null);

  const refresh = () =>
    queryClient.invalidateQueries({ queryKey: securityKeys.status });

  if (!data) return null;
  const { available, totp } = data;
  const few = totp.recoveryCodesRemaining <= 3;

  return (
    <>
      {available.totp && (
        <Section
          id="security"
          title={t("settingsTwoFactor")}
          description={t("settingsTwoFactorHelp")}
        >
          {data.required && (
            <Row className="block">
              <FormAlert tone="info">
                {t("settingsTwoFactorRequiredNotice")}
              </FormAlert>
            </Row>
          )}
          <Row>
            <IconTile tone={totp.enabled ? "ok" : undefined}>
              {totp.enabled ? <ShieldCheck /> : <Smartphone />}
            </IconTile>
            <RowText
              title={t("authEnrollAuthenticatorApp")}
              saved={
                totp.enabled ? (
                  <Badge tone="ok">{t("settingsTwoFactorOn")}</Badge>
                ) : (
                  <Badge>{t("settingsTwoFactorOff")}</Badge>
                )
              }
              text={
                totp.enabled
                  ? [
                      totp.enabledAt &&
                        t("settingsTwoFactorAddedOn", {
                          date: dayOf(totp.enabledAt, locale),
                        }),
                      lastUsedLabel(t, locale, totp.lastUsedAt),
                    ]
                      .filter(Boolean)
                      .join(" · ")
                  : t("settingsTwoFactorAppHint")
              }
            />
            {totp.enabled ? (
              <div className="flex gap-2">
                <Button
                  variant="secondary"
                  onClick={() => setDialog("replace")}
                >
                  {t("settingsTwoFactorReplace")}
                </Button>
                <Button
                  variant="danger"
                  className="shadow-[inset_0_0_0_1px_color-mix(in_srgb,var(--late)_40%,transparent)]"
                  onClick={() => setDialog("disable")}
                >
                  {t("settingsTwoFactorTurnOff")}
                </Button>
              </div>
            ) : (
              <Button onClick={() => setDialog("setup")}>
                {t("settingsTwoFactorSetUp")}
              </Button>
            )}
          </Row>
          {totp.enabled && (
            <Row>
              <IconTile>
                <KeyRound />
              </IconTile>
              <RowText
                title={t("authRecoveryCodesList")}
                saved={
                  <Badge tone={few ? "warn" : "default"}>
                    {t("settingsRecoveryCodesLeft", {
                      count: totp.recoveryCodesRemaining,
                      total: 10,
                    })}
                  </Badge>
                }
                text={t("settingsRecoveryCodesHelp")}
              />
              <Button variant="secondary" onClick={() => setDialog("codes")}>
                {t("settingsRecoveryCodesNew")}
              </Button>
            </Row>
          )}
        </Section>
      )}

      <TotpSetupDialog
        setup={setup}
        onCancel={() => setSetup(null)}
        onConfirm={async (code) => {
          const result = await enableTotp(code);
          // Every other session just ended, and so did the refresh token this
          // one held: keep the new pair, or this session ends in 15 minutes.
          setAccessToken(result.access_token);
          setRefreshToken(result.refresh_token);
          setSetup(null);
          setCodes({
            list: result.recoveryCodes,
            step: t("authTwoFactorStep", { step: 2, total: 2 }),
            intro: t("authRecoveryCodesIntroNew"),
          });
          void refresh();
        }}
      />
      <RecoveryCodesDialog
        codes={codes?.list ?? null}
        step={codes?.step}
        intro={codes?.intro}
        onDone={() => setCodes(null)}
      />

      <CodeConfirmDialog
        open={dialog === "setup"}
        onOpenChange={(open) => !open && setDialog(null)}
        title={t("settingsTwoFactorSetUpTitle")}
        description={t("settingsTwoFactorSetUpText")}
        confirmLabel={t("settingsTwoFactorContinue")}
        busyLabel={t("settingsTwoFactorStarting")}
        needsPassword
        needsCode={false}
        allowRecovery={false}
        onConfirm={async ({ password }) => {
          setSetup(await setupTotp({ password }));
        }}
      />
      <CodeConfirmDialog
        open={dialog === "replace"}
        onOpenChange={(open) => !open && setDialog(null)}
        title={t("settingsTwoFactorReplaceTitle")}
        description={t("settingsTwoFactorReplacePasswordText")}
        confirmLabel={t("settingsTwoFactorContinue")}
        busyLabel={t("settingsTwoFactorChecking")}
        needsPassword
        allowRecovery
        onConfirm={async ({ password, code, isRecoveryCode }) => {
          setSetup(
            await setupTotp(
              isRecoveryCode
                ? { password, recoveryCode: code }
                : { password, code },
            ),
          );
        }}
      />
      <CodeConfirmDialog
        open={dialog === "disable"}
        onOpenChange={(open) => !open && setDialog(null)}
        title={t("settingsTwoFactorTurnOffTitle")}
        description={t("settingsTwoFactorTurnOffText")}
        confirmLabel={t("settingsTwoFactorTurnOff")}
        busyLabel={t("settingsTwoFactorTurningOff")}
        variant="destructive"
        needsPassword
        allowRecovery
        onConfirm={async ({ password, code, isRecoveryCode }) => {
          await disableTotp(
            isRecoveryCode
              ? { password, recoveryCode: code }
              : { password, code },
          );
          await refresh();
          toast.success(t("settingsTwoFactorTurnedOff"));
        }}
      />
      <CodeConfirmDialog
        open={dialog === "codes"}
        onOpenChange={(open) => !open && setDialog(null)}
        title={t("settingsRecoveryCodesNewTitle")}
        description={t("settingsRecoveryCodesNewText")}
        confirmLabel={t("settingsRecoveryCodesNew")}
        busyLabel={t("settingsRecoveryCodesGetting")}
        needsPassword
        allowRecovery={false}
        onConfirm={async ({ password, code }) => {
          const result = await regenerateRecoveryCodes({ password, code });
          setCodes({
            list: result.recoveryCodes,
            intro: t("settingsRecoveryCodesReplaced"),
          });
          void refresh();
        }}
      />
    </>
  );
}
