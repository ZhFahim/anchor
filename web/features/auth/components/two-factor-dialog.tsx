"use client";

import { useTranslations } from "next-intl";
import * as React from "react";
import { Dialog, DialogContent } from "@/components/ui/dialog";
import { toast } from "@/components/ui/toast";
import { useLastShown } from "@/lib/hooks/use-last-shown";
import {
  disableTotp,
  enableTotp,
  enrollTotpEnable,
  enrollTotpSetup,
  regenerateRecoveryCodes,
  setupTotp,
} from "../api";
import { setAccessToken, setRefreshToken } from "../store";
import type { Session, TotpSetup } from "../types";
import { twoFactorFailure } from "../utils/two-factor";
import {
  CodesStep,
  type Proof,
  ProofStep,
  ScanStep,
} from "./two-factor-dialog-steps";

/**
 * Keep the same object while it is open: a new one starts the task over.
 */
export type TwoFactorTask =
  | { kind: "set-up" }
  | { kind: "replace" }
  | { kind: "turn-off" }
  | { kind: "new-codes" }
  | { kind: "enroll"; challenge: string };

type Step =
  | { name: "proof" }
  | { name: "scan"; setup: TotpSetup | null; loadFailed?: string }
  | { name: "codes"; codes: string[] };

const firstStep = (task: TwoFactorTask): Step =>
  task.kind === "enroll" ? { name: "scan", setup: null } : { name: "proof" };

export function TwoFactorDialog({
  task,
  onClose,
  onSignedIn,
  onExpired,
}: {
  task: TwoFactorTask | null;
  /** `changed` is true once something was saved. */
  onClose: (changed: boolean) => void;
  /** Enroll only: the session that comes once the codes are saved. */
  onSignedIn?: (session: Session) => void;
  /** Enroll only: the sign-in this belongs to ran out. */
  onExpired?: () => void;
}) {
  const shownTask = useLastShown(task, !!task);
  const [step, setStep] = React.useState<Step>({ name: "proof" });
  const [changed, setChanged] = React.useState(false);
  const [isBusy, setIsBusy] = React.useState(false);
  const session = React.useRef<Session | null>(null);

  React.useEffect(() => {
    if (!task) return;
    setStep(firstStep(task));
    setChanged(false);
    setIsBusy(false);
    session.current = null;
  }, [task]);

  const isOnCodes = step.name === "codes";
  const canClose = !isOnCodes && !isBusy;
  return (
    <Dialog
      open={!!task}
      onOpenChange={(open) => !open && canClose && onClose(changed)}
    >
      <DialogContent
        size="md"
        showClose={!isOnCodes}
        onEscapeKeyDown={(e) => !canClose && e.preventDefault()}
        onInteractOutside={(e) => e.preventDefault()}
      >
        {shownTask && (
          <TaskSteps
            task={shownTask}
            step={step}
            setStep={setStep}
            setIsBusy={setIsBusy}
            onChanged={() => setChanged(true)}
            onSession={(next) => {
              session.current = next;
            }}
            onCancel={() => onClose(changed)}
            onDone={() => {
              if (session.current) onSignedIn?.(session.current);
              onClose(true);
            }}
            onExpired={onExpired}
          />
        )}
      </DialogContent>
    </Dialog>
  );
}

function TaskSteps({
  task,
  step,
  setStep,
  setIsBusy,
  onChanged,
  onSession,
  onCancel,
  onDone,
  onExpired,
}: {
  task: TwoFactorTask;
  step: Step;
  setStep: (step: Step) => void;
  setIsBusy: (isBusy: boolean) => void;
  onChanged: () => void;
  onSession: (session: Session) => void;
  onCancel: () => void;
  onDone: () => void;
  onExpired?: () => void;
}) {
  const t = useTranslations();
  const isEnroll = task.kind === "enroll";
  const total = task.kind === "set-up" || task.kind === "replace" ? 3 : 2;
  const stepLine = (n: number) => t("authTwoFactorStep", { step: n, total });
  const challenge = task.kind === "enroll" ? task.challenge : null;

  const whileBusy =
    <T,>(run: (input: T) => Promise<void>) =>
    async (input: T) => {
      setIsBusy(true);
      try {
        await run(input);
      } finally {
        setIsBusy(false);
      }
    };

  // Once per challenge: each start makes a new key.
  const expire = React.useRef(onExpired);
  React.useEffect(() => {
    expire.current = onExpired;
  });
  const loads = React.useRef(0);
  const loadEnrollSetup = React.useCallback(() => {
    if (!challenge) return;
    const load = ++loads.current;
    setStep({ name: "scan", setup: null });
    enrollTotpSetup(challenge).then(
      (setup) => {
        if (load === loads.current) setStep({ name: "scan", setup });
      },
      (error: unknown) => {
        if (load !== loads.current) return;
        const failure = twoFactorFailure(error);
        if (failure.kind === "expired") return expire.current?.();
        setStep({
          name: "scan",
          setup: null,
          loadFailed:
            failure.kind === "network"
              ? t("errorUnreachable")
              : t("authEnrollStartFailed"),
        });
      },
    );
  }, [challenge, setStep, t]);
  React.useEffect(() => {
    loadEnrollSetup();
  }, [loadEnrollSetup]);

  const showCodes = (codes: string[]) => {
    onChanged();
    setStep({ name: "codes", codes });
  };

  if (step.name === "proof") {
    switch (task.kind) {
      case "set-up":
      case "replace": {
        const isReplace = task.kind === "replace";
        return (
          <ProofStep
            heading={{
              title: isReplace
                ? t("settingsTwoFactorReplaceTitle")
                : t("settingsTwoFactorTurnOnTitle"),
              description: stepLine(1),
            }}
            hint={
              isReplace
                ? t("settingsTwoFactorReplaceHint")
                : t("settingsTwoFactorPasswordHint")
            }
            needsCode={isReplace}
            allowRecovery
            confirmLabel={t("settingsTwoFactorContinue")}
            busyLabel={t("settingsTwoFactorChecking")}
            onCancel={onCancel}
            onSubmit={whileBusy(async (proof: Proof) => {
              setStep({ name: "scan", setup: await setupTotp(proof) });
            })}
          />
        );
      }
      case "turn-off":
        return (
          <ProofStep
            heading={{
              title: t("settingsTwoFactorTurnOffTitle"),
              description: t("settingsTwoFactorTurnOffText"),
            }}
            needsCode
            allowRecovery
            isDestructive
            confirmLabel={t("settingsTwoFactorTurnOff")}
            busyLabel={t("settingsTwoFactorTurningOff")}
            onCancel={onCancel}
            onSubmit={whileBusy(async (proof: Proof) => {
              await disableTotp(proof);
              toast.success(t("settingsTwoFactorTurnedOff"));
              onDone();
            })}
          />
        );
      case "new-codes":
        return (
          <ProofStep
            heading={{
              title: t("settingsRecoveryCodesNewTitle"),
              description: t("settingsRecoveryCodesNewText"),
            }}
            needsCode
            allowRecovery={false}
            confirmLabel={t("settingsRecoveryCodesNew")}
            busyLabel={t("settingsRecoveryCodesGetting")}
            onCancel={onCancel}
            onSubmit={whileBusy(async ({ password, code }: Proof) => {
              const result = await regenerateRecoveryCodes({
                password,
                code: code ?? "",
              });
              showCodes(result.recoveryCodes);
            })}
          />
        );
      case "enroll":
        return null;
    }
  }

  if (step.name === "scan")
    return (
      <ScanStep
        heading={{
          title: t("authTotpSetupTitle"),
          description: stepLine(isEnroll ? 1 : 2),
        }}
        setup={step.setup}
        hasSession={!isEnroll}
        loadFailed={step.loadFailed}
        onRetry={loadEnrollSetup}
        onCancel={onCancel}
        onExpired={onExpired}
        onSubmit={whileBusy(async (code: string) => {
          if (challenge) {
            const { recoveryCodes, ...rest } = await enrollTotpEnable({
              challenge,
              code,
            });
            onSession(rest);
            showCodes(recoveryCodes);
            return;
          }
          // Turning it on ends every session; carry on with the new pair.
          const result = await enableTotp(code);
          setAccessToken(result.access_token);
          setRefreshToken(result.refresh_token);
          showCodes(result.recoveryCodes);
        })}
      />
    );

  return (
    <CodesStep
      heading={{
        title: t("authRecoveryCodesTitle"),
        description:
          task.kind === "new-codes"
            ? t("authRecoveryCodesKeepSafe")
            : stepLine(total),
      }}
      codes={step.codes}
      intro={
        task.kind === "new-codes" || task.kind === "replace"
          ? t("settingsRecoveryCodesReplaced")
          : t("authRecoveryCodesIntroNew")
      }
      onDone={onDone}
    />
  );
}
