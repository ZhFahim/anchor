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
import {
  TwoFactorDialog,
  type TwoFactorTask,
} from "@/features/auth/components/two-factor-dialog";
import {
  lastUsedLabel,
  RECOVERY_CODE_COUNT,
} from "@/features/auth/utils/two-factor";
import { formatShortDate } from "@/lib/dates";
import { useRetry } from "@/lib/hooks/use-retry";
import { cn } from "@/lib/utils";
import { twoFactorKeys, useTwoFactor } from "../hooks/use-two-factor";
import { Row, RowText, Section } from "./settings-blocks";

const SECTION_ID = "two-factor";

const FEW_RECOVERY_CODES = 3;

function IconTile({
  children,
  isOn,
}: {
  children: React.ReactNode;
  isOn?: boolean;
}) {
  return (
    <span
      aria-hidden
      className={cn(
        "grid size-9.5 flex-none place-items-center rounded-lg bg-muted text-muted-foreground [&_svg]:size-4.5",
        isOn &&
          "bg-[color-mix(in_srgb,var(--added)_14%,var(--card))] text-added-ink",
      )}
    >
      {children}
    </span>
  );
}

export function TwoFactorSection() {
  const t = useTranslations();
  const { status, isManagedElsewhere, providerName, isHidden } = useTwoFactor();
  const statusRetry = useRetry(status.refetch);

  if (isHidden) return null;
  if (isManagedElsewhere)
    return (
      <Section id={SECTION_ID} title={t("settingsTwoFactor")}>
        <Row>
          <RowText
            title={
              providerName
                ? t("settingsTwoFactorManagedBy", { provider: providerName })
                : t("settingsTwoFactorManagedElsewhere")
            }
            text={t("settingsTwoFactorManagedText")}
          />
        </Row>
      </Section>
    );

  if (status.isError || statusRetry.isRetrying)
    return (
      <Section id={SECTION_ID} title={t("settingsTwoFactor")}>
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
      <Section id={SECTION_ID} title={t("settingsTwoFactor")}>
        <Row className="gap-3.5" aria-busy="true">
          <Skeleton className="size-9.5 flex-none rounded-lg" />
          <span className="grid flex-1 gap-2">
            <Skeleton className="h-3.5 w-1/3" />
            <Skeleton className="h-3 w-2/3" />
          </span>
        </Row>
      </Section>
    );
  if (!status.data.available.totp) return null;

  return <TwoFactorRows />;
}

function TwoFactorRows() {
  const t = useTranslations();
  const locale = useLocale();
  const queryClient = useQueryClient();
  const { status } = useTwoFactor();
  const [task, setTask] = React.useState<TwoFactorTask | null>(null);
  const data = status.data;
  if (!data) return null;
  const { totp } = data;
  const remaining = totp.recoveryCodesRemaining;

  return (
    <Section
      id={SECTION_ID}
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
        <IconTile isOn={totp.enabled}>
          {totp.enabled ? <ShieldCheck /> : <Smartphone />}
        </IconTile>
        <RowText
          title={t("settingsTwoFactorApp")}
          saved={
            totp.enabled ? (
              <Badge tone="ok">{t("settingsTwoFactorOn")}</Badge>
            ) : (
              <Badge>{t("settingsTwoFactorOff")}</Badge>
            )
          }
          text={
            totp.enabled
              ? t("settingsTwoFactorAppDetails", {
                  turnedOn: totp.enabledAt
                    ? formatShortDate(new Date(totp.enabledAt), locale)
                    : "",
                  lastUsed: lastUsedLabel(t, locale, totp.lastUsedAt),
                })
              : t("settingsTwoFactorAppHint")
          }
        />
        {totp.enabled ? (
          <div className="flex gap-2">
            <Button
              variant="secondary"
              onClick={() => setTask({ kind: "replace" })}
            >
              {t("settingsTwoFactorReplace")}
            </Button>
            {data.canTurnOff && (
              <Button
                variant="danger"
                onClick={() => setTask({ kind: "turn-off" })}
              >
                {t("settingsTwoFactorTurnOff")}
              </Button>
            )}
          </div>
        ) : (
          <Button onClick={() => setTask({ kind: "set-up" })}>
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
              <Badge
                tone={remaining <= FEW_RECOVERY_CODES ? "warn" : "default"}
              >
                {t("settingsRecoveryCodesLeft", {
                  count: remaining,
                  total: RECOVERY_CODE_COUNT,
                })}
              </Badge>
            }
            text={t("settingsRecoveryCodesHelp")}
          />
          <Button
            variant="secondary"
            onClick={() => setTask({ kind: "new-codes" })}
          >
            {t("settingsRecoveryCodesNew")}
          </Button>
        </Row>
      )}
      <TwoFactorDialog
        task={task}
        onClose={(changed) => {
          setTask(null);
          if (changed)
            void queryClient.invalidateQueries({
              queryKey: twoFactorKeys.status,
            });
        }}
      />
    </Section>
  );
}
