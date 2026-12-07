"use client";

import { ArrowLeft } from "lucide-react";
import { useTranslations } from "next-intl";
import * as React from "react";
import { Button } from "@/components/ui/button";
import { Field } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { OtpInput, type OtpInputHandle } from "@/components/ui/otp-input";
import { isOtpComplete } from "@/lib/otp";
import { useTwoFactorLogin } from "../hooks/use-auth";
import {
  describeFailure,
  formatRecoveryCode,
  isRecoveryCode,
  type TwoFactorFailure,
  twoFactorFailure,
} from "../utils/two-factor";
import { AuthHeading, AuthMessage, linkButtonClass } from "./auth-parts";

export function TwoFactorCodeStep({
  email,
  challenge,
  onBack,
  onExpired,
}: {
  /** Left out after a provider sign-in. */
  email?: string;
  challenge: string;
  onBack: () => void;
  onExpired: () => void;
}) {
  const t = useTranslations();
  const verify = useTwoFactorLogin();
  const [mode, setMode] = React.useState<"code" | "recovery">("code");
  const [code, setCode] = React.useState("");
  const [recoveryCode, setRecoveryCode] = React.useState("");
  const [failure, setFailure] = React.useState<TwoFactorFailure | null>(null);
  const otp = React.useRef<OtpInputHandle>(null);
  const recoveryField = React.useRef<HTMLInputElement>(null);
  const isRecovery = mode === "recovery";
  const isLocked = failure?.kind === "locked";
  const lockedFor = isLocked ? failure.retryAfterSeconds : 0;

  React.useEffect(() => {
    if (!lockedFor) return;
    const timer = window.setTimeout(() => setFailure(null), lockedFor * 1000);
    return () => window.clearTimeout(timer);
  }, [lockedFor]);

  const isPending = verify.isPending;
  React.useEffect(() => {
    if (isPending || failure?.kind !== "wrong-code") return;
    if (isRecovery) recoveryField.current?.focus();
    else otp.current?.focus();
  }, [isPending, failure, isRecovery]);

  // Set at once, where isPending waits for a render.
  const isSending = React.useRef(false);
  const submit = (dto: { code: string } | { recoveryCode: string }) => {
    if (isSending.current) return;
    isSending.current = true;
    setFailure(null);
    verify.mutate(
      { challenge, ...dto },
      {
        onSettled: () => {
          isSending.current = false;
        },
        onError: (error) => {
          const next = twoFactorFailure(error);
          if (next.kind === "expired") return onExpired();
          setFailure(next);
          if (next.kind === "wrong-code" || next.kind === "locked") {
            setCode("");
            setRecoveryCode("");
          }
        },
      },
    );
  };

  const switchMode = (next: "code" | "recovery") => {
    setMode(next);
    setFailure(null);
  };
  const canSubmit = isRecovery
    ? isRecoveryCode(recoveryCode)
    : isOtpComplete(code);

  return (
    <>
      {isRecovery ? (
        <AuthHeading
          title={t("authTwoFactorRecoveryTitle")}
          sub={t("authTwoFactorRecoverySubtitle")}
        />
      ) : (
        <AuthHeading
          title={t("authTwoFactorTitle")}
          sub={
            email
              ? t.rich("authTwoFactorSubtitle", {
                  email,
                  b: (chunks) => (
                    <b className="font-semibold text-foreground">{chunks}</b>
                  ),
                })
              : t("authTwoFactorSubtitleNoEmail")
          }
        />
      )}
      {failure && (
        <AuthMessage>
          {describeFailure(t, failure, { recovery: isRecovery })}
        </AuthMessage>
      )}
      <form
        className="grid gap-3.5"
        onSubmit={(e) => {
          e.preventDefault();
          if (!canSubmit || isLocked) return;
          submit(
            isRecovery
              ? { recoveryCode: formatRecoveryCode(recoveryCode) }
              : { code },
          );
        }}
      >
        {isRecovery ? (
          <Field label={t("authRecoveryCodeLabel")}>
            <Input
              ref={recoveryField}
              mono
              autoFocus
              autoComplete="off"
              autoCapitalize="none"
              placeholder={t("authRecoveryCodePlaceholder")}
              value={recoveryCode}
              disabled={isPending || isLocked}
              boxClassName="h-field-large"
              onChange={(e) => {
                setRecoveryCode(formatRecoveryCode(e.target.value));
                if (failure?.kind === "wrong-code") setFailure(null);
              }}
            />
          </Field>
        ) : (
          <OtpInput
            ref={otp}
            autoFocus
            label={t("authTwoFactorCodeLabel")}
            value={code}
            onChange={(next) => {
              setCode(next);
              if (failure?.kind === "wrong-code") setFailure(null);
            }}
            onComplete={(value) => submit({ code: value })}
            disabled={isPending || isLocked}
            invalid={failure?.kind === "wrong-code"}
          />
        )}
        <Button
          type="submit"
          size="lg"
          className="w-full"
          disabled={!canSubmit || isLocked}
          busy={isPending && t("authVerifying")}
        >
          {t("authVerify")}
        </Button>
      </form>
      <div className="grid justify-items-center gap-3 text-ui">
        {/* Recovery codes share the lock. */}
        {!isLocked && (
          <button
            type="button"
            className={linkButtonClass}
            onClick={() => switchMode(isRecovery ? "code" : "recovery")}
          >
            {isRecovery
              ? t("authUseAuthenticatorCode")
              : t("authUseRecoveryCode")}
          </button>
        )}
        <button
          type="button"
          className={`${linkButtonClass} inline-flex items-center gap-1.5 [&_svg]:size-3.5`}
          onClick={onBack}
        >
          <ArrowLeft aria-hidden />
          {t("authBackToSignIn")}
        </button>
      </div>
      {isRecovery && (
        <AuthMessage tone="info">{t("authRecoveryAfterSignIn")}</AuthMessage>
      )}
    </>
  );
}
