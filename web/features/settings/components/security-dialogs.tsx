"use client";

import { useMutation } from "@tanstack/react-query";
import { useTranslations } from "next-intl";
import * as React from "react";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogBody,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Field, FormAlert } from "@/components/ui/field";
import { Input, PasswordInput } from "@/components/ui/input";
import { OtpInput, type OtpInputHandle } from "@/components/ui/otp-input";
import { linkButtonClass } from "@/features/auth/components/auth-parts";
import { isOtpComplete } from "@/features/auth/utils/otp";
import {
  describeFailure,
  formatRecoveryCode,
  isRecoveryCode,
  type TwoFactorFailure,
  twoFactorFailure,
} from "@/features/auth/utils/two-factor";
import { useLastShown } from "@/lib/hooks/use-last-shown";

export interface CodeConfirmation {
  password: string;
  /** An authenticator code, or a recovery code. */
  code: string;
  isRecoveryCode: boolean;
}

/**
 * Asks for what proves it’s you before a change to two-factor: the password
 * and/or a code from the app, or a recovery code instead. Without
 * `needsCode` it asks for the password alone.
 */
export function CodeConfirmDialog({
  open,
  onOpenChange,
  title,
  description,
  confirmLabel,
  busyLabel,
  variant = "primary",
  needsPassword,
  needsCode = true,
  allowRecovery,
  onConfirm,
}: {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  title: string;
  description: React.ReactNode;
  confirmLabel: string;
  busyLabel: string;
  variant?: "primary" | "destructive";
  needsPassword: boolean;
  needsCode?: boolean;
  allowRecovery: boolean;
  /** Rejects with the server’s error when something is wrong. */
  onConfirm: (input: CodeConfirmation) => Promise<void>;
}) {
  const t = useTranslations();
  const shownTitle = useLastShown(title, open);
  const shownDescription = useLastShown(description, open);
  const shownLabel = useLastShown(confirmLabel, open);
  const [password, setPassword] = React.useState("");
  const [code, setCode] = React.useState("");
  const [recovery, setRecovery] = React.useState("");
  const [useRecovery, setUseRecovery] = React.useState(false);
  const [failure, setFailure] = React.useState<TwoFactorFailure | null>(null);
  const otp = React.useRef<OtpInputHandle>(null);

  const confirm = useMutation({
    mutationFn: onConfirm,
    onSuccess: () => onOpenChange(false),
    onError: (error) => {
      const next = twoFactorFailure(error);
      setFailure(next);
      if (next.kind === "wrong-code") {
        setCode("");
        setRecovery("");
      }
    },
  });
  const isPending = confirm.isPending;
  const resetConfirm = confirm.reset;

  React.useEffect(() => {
    if (!open) return;
    setPassword("");
    setCode("");
    setRecovery("");
    setUseRecovery(false);
    setFailure(null);
    resetConfirm();
  }, [open, resetConfirm]);
  React.useEffect(() => {
    if (!isPending && failure?.kind === "wrong-code") otp.current?.focus();
  }, [isPending, failure]);

  const locked = failure?.kind === "locked";
  const hasCode =
    !needsCode ||
    (useRecovery ? isRecoveryCode(recovery) : isOtpComplete(code));
  const canSubmit = hasCode && (!needsPassword || !!password) && !locked;
  const passwordError =
    failure?.kind === "wrong-password" ? describeFailure(t, failure) : null;

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => !isPending && onOpenChange(next)}
    >
      <DialogContent>
        <form
          className="contents"
          onSubmit={(e) => {
            e.preventDefault();
            if (!canSubmit || confirm.isPending) return;
            setFailure(null);
            confirm.mutate({
              password,
              code: useRecovery ? formatRecoveryCode(recovery) : code,
              isRecoveryCode: useRecovery,
            });
          }}
        >
          <DialogHeader>
            <DialogTitle>{shownTitle}</DialogTitle>
            <DialogDescription>{shownDescription}</DialogDescription>
          </DialogHeader>
          <DialogBody>
            {needsPassword && (
              <Field label={t("authPasswordLabel")} error={passwordError}>
                <PasswordInput
                  autoFocus
                  autoComplete="current-password"
                  value={password}
                  disabled={isPending}
                  onChange={(e) => {
                    setPassword(e.target.value);
                    if (failure?.kind === "wrong-password") setFailure(null);
                  }}
                />
              </Field>
            )}
            {!needsCode ? null : useRecovery ? (
              <Field label={t("authRecoveryCodeLabel")}>
                <Input
                  mono
                  autoFocus={!needsPassword}
                  autoComplete="off"
                  autoCapitalize="none"
                  placeholder={t("authRecoveryCodePlaceholder")}
                  value={recovery}
                  disabled={isPending || locked}
                  onChange={(e) => {
                    setRecovery(formatRecoveryCode(e.target.value));
                    if (failure?.kind === "wrong-code") setFailure(null);
                  }}
                />
              </Field>
            ) : (
              <div className="grid gap-2">
                <span className="font-semibold text-foreground text-meta">
                  {t("authTwoFactorCodeLabel")}
                </span>
                <OtpInput
                  ref={otp}
                  autoFocus={!needsPassword}
                  label={t("authTwoFactorCodeLabel")}
                  value={code}
                  onChange={(next) => {
                    setCode(next);
                    if (failure?.kind === "wrong-code") setFailure(null);
                  }}
                  disabled={isPending || locked}
                  invalid={failure?.kind === "wrong-code"}
                  className="[&_input]:h-12"
                />
              </div>
            )}
            {needsCode && allowRecovery && (
              <button
                type="button"
                className={`${linkButtonClass} justify-self-start text-meta`}
                onClick={() => {
                  setUseRecovery((v) => !v);
                  setFailure(null);
                }}
              >
                {useRecovery
                  ? t("authUseAuthenticatorCode")
                  : t("authUseRecoveryCode")}
              </button>
            )}
            {failure && failure.kind !== "wrong-password" && (
              <FormAlert>
                {describeFailure(t, failure, { recovery: useRecovery })}
              </FormAlert>
            )}
          </DialogBody>
          <DialogFooter>
            <Button
              type="button"
              variant="quiet"
              disabled={isPending}
              onClick={() => onOpenChange(false)}
            >
              {t("commonCancel")}
            </Button>
            <Button
              type="submit"
              variant={variant}
              disabled={!canSubmit}
              busy={isPending && busyLabel}
            >
              {shownLabel}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
