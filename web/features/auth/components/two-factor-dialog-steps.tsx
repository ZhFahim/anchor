"use client";

import { useMutation } from "@tanstack/react-query";
import { Check, Copy, Download, ExternalLink, Printer } from "lucide-react";
import { useTranslations } from "next-intl";
import * as React from "react";
import { Button } from "@/components/ui/button";
import { Checkbox } from "@/components/ui/checkbox";
import {
  DialogBody,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Field, FormAlert } from "@/components/ui/field";
import { Input, PasswordInput } from "@/components/ui/input";
import { OtpInput, type OtpInputHandle } from "@/components/ui/otp-input";
import { Skeleton } from "@/components/ui/skeleton";
import { toast } from "@/components/ui/toast";
import { copyText } from "@/lib/clipboard";
import { useIsPhone } from "@/lib/hooks/use-is-phone";
import { isOtpComplete } from "@/lib/otp";
import type { TotpSetup } from "../types";
import {
  downloadRecoveryCodes,
  printRecoveryCodes,
} from "../utils/recovery-codes-io";
import {
  describeFailure,
  formatRecoveryCode,
  groupSecret,
  isRecoveryCode,
  type TwoFactorFailure,
  twoFactorFailure,
} from "../utils/two-factor";
import { linkButtonClass } from "./auth-parts";

export interface Proof {
  password: string;
  code?: string;
  recoveryCode?: string;
}

interface StepHeading {
  title: string;
  description: string;
}

function Heading({ title, description }: StepHeading) {
  return (
    <DialogHeader>
      <DialogTitle>{title}</DialogTitle>
      <DialogDescription>{description}</DialogDescription>
    </DialogHeader>
  );
}

function useStepRequest<T>(
  run: (input: T) => Promise<void>,
  onExpired?: () => void,
) {
  const [failure, setFailure] = React.useState<TwoFactorFailure | null>(null);
  // Set at once, where isPending waits for a render.
  const isSending = React.useRef(false);
  const request = useMutation({
    mutationFn: run,
    onError: (error) => {
      const next = twoFactorFailure(error);
      if (next.kind === "expired" && onExpired) return onExpired();
      setFailure(next);
    },
    onSettled: () => {
      isSending.current = false;
    },
  });
  return {
    failure,
    clearFailure: () => setFailure(null),
    isPending: request.isPending,
    send: (input: T) => {
      if (isSending.current) return;
      isSending.current = true;
      setFailure(null);
      request.mutate(input);
    },
  };
}

export function ProofStep({
  heading,
  hint,
  needsCode,
  allowRecovery,
  confirmLabel,
  busyLabel,
  isDestructive,
  onCancel,
  onSubmit,
}: {
  heading: StepHeading;
  hint?: string;
  needsCode: boolean;
  allowRecovery: boolean;
  confirmLabel: string;
  busyLabel: string;
  isDestructive?: boolean;
  onCancel: () => void;
  /** Rejects with the server's error when something is wrong. */
  onSubmit: (proof: Proof) => Promise<void>;
}) {
  const t = useTranslations();
  const [password, setPassword] = React.useState("");
  const [code, setCode] = React.useState("");
  const [recoveryCode, setRecoveryCode] = React.useState("");
  const [isRecovery, setIsRecovery] = React.useState(false);
  const otp = React.useRef<OtpInputHandle>(null);
  const passwordField = React.useRef<HTMLInputElement>(null);
  const request = useStepRequest(onSubmit);
  const { failure, isPending } = request;

  React.useEffect(() => {
    if (isPending || !failure) return;
    if (failure.kind === "wrong-password") {
      setPassword("");
      passwordField.current?.focus();
    } else if (failure.kind === "wrong-code" || failure.kind === "locked") {
      setCode("");
      setRecoveryCode("");
      if (failure.kind === "wrong-code") otp.current?.focus();
    }
  }, [isPending, failure]);

  const isLocked = failure?.kind === "locked";
  const hasCode =
    !needsCode ||
    (isRecovery ? isRecoveryCode(recoveryCode) : isOtpComplete(code));
  const canSubmit = hasCode && !!password && !isLocked;
  const passwordError =
    failure?.kind === "wrong-password" ? describeFailure(t, failure) : null;

  return (
    <form
      className="contents"
      onSubmit={(e) => {
        e.preventDefault();
        if (!canSubmit) return;
        request.send({
          password,
          ...(!needsCode
            ? {}
            : isRecovery
              ? { recoveryCode: formatRecoveryCode(recoveryCode) }
              : { code }),
        });
      }}
    >
      <Heading {...heading} />
      <DialogBody>
        {hint && <p className="m-0 text-muted-foreground text-ui">{hint}</p>}
        <Field label={t("authPasswordLabel")} error={passwordError}>
          <PasswordInput
            ref={passwordField}
            autoFocus
            autoComplete="current-password"
            value={password}
            disabled={isPending}
            onChange={(e) => {
              setPassword(e.target.value);
              if (failure?.kind === "wrong-password") request.clearFailure();
            }}
          />
        </Field>
        {needsCode &&
          (isRecovery ? (
            <Field label={t("authRecoveryCodeLabel")}>
              <Input
                mono
                autoComplete="off"
                autoCapitalize="none"
                placeholder={t("authRecoveryCodePlaceholder")}
                value={recoveryCode}
                disabled={isPending || isLocked}
                onChange={(e) => {
                  setRecoveryCode(formatRecoveryCode(e.target.value));
                  if (failure?.kind === "wrong-code") request.clearFailure();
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
                label={t("authTwoFactorCodeLabel")}
                value={code}
                onChange={(next) => {
                  setCode(next);
                  if (failure?.kind === "wrong-code") request.clearFailure();
                }}
                disabled={isPending || isLocked}
                invalid={failure?.kind === "wrong-code"}
                className="[&_input]:h-12"
              />
            </div>
          ))}
        {needsCode && allowRecovery && !isLocked && (
          <button
            type="button"
            className={`${linkButtonClass} justify-self-start text-meta`}
            onClick={() => {
              setIsRecovery((value) => !value);
              request.clearFailure();
            }}
          >
            {isRecovery
              ? t("authUseAuthenticatorCode")
              : t("authUseRecoveryCode")}
          </button>
        )}
        {failure && failure.kind !== "wrong-password" && (
          <FormAlert>
            {describeFailure(t, failure, { recovery: isRecovery })}
          </FormAlert>
        )}
      </DialogBody>
      <DialogFooter>
        <Button
          type="button"
          variant="quiet"
          disabled={isPending}
          onClick={onCancel}
        >
          {t("commonCancel")}
        </Button>
        <Button
          type="submit"
          variant={isDestructive ? "destructive" : "primary"}
          disabled={!canSubmit}
          busy={isPending && busyLabel}
        >
          {confirmLabel}
        </Button>
      </DialogFooter>
    </form>
  );
}

/** Dark modules on a light tile, so it scans in either theme. */
function QrCode({ uri }: { uri: string }) {
  const t = useTranslations();
  const [src, setSrc] = React.useState<string | null>(null);
  React.useEffect(() => {
    let isCancelled = false;
    setSrc(null);
    import("qrcode")
      .then((qr) =>
        qr.toDataURL(uri, {
          errorCorrectionLevel: "M",
          margin: 1,
          width: 320,
          color: { dark: "#14161c", light: "#ffffff" },
        }),
      )
      .then((url) => {
        if (!isCancelled) setSrc(url);
      })
      .catch(() => {});
    return () => {
      isCancelled = true;
    };
  }, [uri]);

  return (
    <div className="grid size-44 flex-none place-items-center rounded-xl bg-white p-1.5 shadow-[inset_0_0_0_1px_var(--border)]">
      {src ? (
        <img
          src={src}
          alt={t("authTotpQrAlt")}
          className="size-full [image-rendering:pixelated]"
        />
      ) : (
        <Skeleton className="size-full rounded-lg" />
      )}
    </div>
  );
}

function SecretKey({ secret }: { secret: string }) {
  const t = useTranslations();
  return (
    <div className="flex min-w-0 items-start gap-2 rounded-field bg-[color-mix(in_srgb,var(--foreground)_3%,var(--card))] px-3 py-2 shadow-[inset_0_0_0_1px_var(--border)]">
      <code
        data-testid="setup-key"
        className="min-w-0 flex-1 select-all text-balance break-words font-mono text-meta leading-6 tracking-[.01em]"
      >
        {groupSecret(secret)}
      </code>
      <button
        type="button"
        aria-label={t("authTotpCopyKey")}
        onClick={() =>
          copyText(secret).then(
            () => toast.success(t("authTotpKeyCopied")),
            () => toast.error(t("authTotpKeyCopyFailed")),
          )
        }
        className="-mr-1.5 mt-px grid size-7 flex-none cursor-pointer place-items-center rounded-sm border-0 bg-transparent text-muted-foreground hover:bg-foreground/6 hover:text-foreground [&_svg]:size-4"
      >
        <Copy aria-hidden />
      </button>
    </div>
  );
}

function StepNumber({ n, children }: { n: number; children: React.ReactNode }) {
  return (
    <p className="m-0 flex items-center gap-2.5 font-medium text-ui">
      <span
        aria-hidden
        className="grid size-6 flex-none place-items-center rounded-full bg-primary font-bold text-note text-small"
      >
        {n}
      </span>
      {children}
    </p>
  );
}

export function ScanStep({
  heading,
  setup,
  hasSession,
  loadFailed,
  onRetry,
  onCancel,
  onSubmit,
  onExpired,
}: {
  heading: StepHeading;
  /** Null while it loads. */
  setup: TotpSetup | null;
  /** Turning it on then ends this person's other sessions. */
  hasSession: boolean;
  loadFailed?: string | null;
  onRetry?: () => void;
  onCancel: () => void;
  /** Rejects with the server's error when the code is wrong. */
  onSubmit: (code: string) => Promise<void>;
  onExpired?: () => void;
}) {
  const t = useTranslations();
  const isPhone = useIsPhone();
  const [code, setCode] = React.useState("");
  const otp = React.useRef<OtpInputHandle>(null);
  const request = useStepRequest(onSubmit, onExpired);
  const { failure, isPending } = request;
  const isLocked = failure?.kind === "locked";

  React.useEffect(() => {
    if (isPending || !failure) return;
    if (failure.kind === "wrong-code" || failure.kind === "locked") setCode("");
    if (failure.kind === "wrong-code") otp.current?.focus();
  }, [isPending, failure]);

  React.useEffect(() => {
    if (setup && !isPhone) otp.current?.focus();
  }, [setup, isPhone]);

  const submit = (value: string) => {
    if (isOtpComplete(value) && !isLocked) request.send(value);
  };

  return (
    <form
      className="contents"
      onSubmit={(e) => {
        e.preventDefault();
        submit(code);
      }}
    >
      <Heading {...heading} />
      <DialogBody className="gap-4">
        {loadFailed ? (
          <FormAlert
            action={
              onRetry && (
                <Button variant="secondary" size="sm" onClick={onRetry}>
                  {t("commonRetry")}
                </Button>
              )
            }
          >
            {loadFailed}
          </FormAlert>
        ) : (
          <>
            <StepNumber n={1}>
              <span className="max-md:hidden">{t("authTotpScan")}</span>
              <span className="md:hidden">
                {t("authTotpAddToApp", { app: t("appName") })}
              </span>
            </StepNumber>
            {setup ? (
              <div className="flex items-center gap-4 max-md:flex-col max-md:items-stretch">
                <div className="max-md:hidden">
                  <QrCode uri={setup.otpauthUri} />
                </div>
                <Button asChild className="md:hidden">
                  <a href={setup.otpauthUri}>
                    <ExternalLink aria-hidden />
                    {t("authTotpOpenApp")}
                  </a>
                </Button>
                <div className="grid min-w-0 flex-1 gap-2">
                  <span className="text-meta text-muted-foreground">
                    <span className="max-md:hidden">
                      {t("authTotpCantScan")}
                    </span>
                    <span className="md:hidden">{t("authTotpOrEnterKey")}</span>
                  </span>
                  <SecretKey secret={setup.secret} />
                </div>
              </div>
            ) : (
              <Skeleton className="h-44 w-full rounded-xl max-md:h-24" />
            )}
            <StepNumber n={2}>{t("authTotpEnterCode")}</StepNumber>
            <OtpInput
              ref={otp}
              autoFocus={!isPhone}
              label={t("authTwoFactorCodeLabel")}
              value={code}
              onChange={(next) => {
                setCode(next);
                if (failure?.kind === "wrong-code") request.clearFailure();
              }}
              onComplete={submit}
              disabled={!setup || isPending || isLocked}
              invalid={failure?.kind === "wrong-code"}
              className="max-w-93 max-md:max-w-none"
            />
            {failure && <FormAlert>{describeFailure(t, failure)}</FormAlert>}
            {hasSession && (
              <FormAlert tone="info">{t("authTotpSignsOutOthers")}</FormAlert>
            )}
          </>
        )}
      </DialogBody>
      <DialogFooter>
        <Button
          type="button"
          variant="quiet"
          disabled={isPending}
          onClick={onCancel}
        >
          {t("commonCancel")}
        </Button>
        <Button
          type="submit"
          disabled={!setup || !isOtpComplete(code) || isLocked}
          busy={isPending && t("authTotpTurningOn")}
        >
          <Check aria-hidden />
          {t("authTotpTurnOn")}
        </Button>
      </DialogFooter>
    </form>
  );
}

export function CodesStep({
  heading,
  codes,
  intro,
  onDone,
}: {
  heading: StepHeading;
  codes: string[];
  intro: string;
  onDone: () => void;
}) {
  const t = useTranslations();
  const [isSaved, setIsSaved] = React.useState(false);
  const checkId = React.useId();

  return (
    <>
      <Heading {...heading} />
      <DialogBody>
        <p className="m-0 text-muted-foreground text-ui leading-[1.55]">
          {intro}{" "}
          <b className="font-semibold text-foreground">
            {t("authRecoveryCodesShownOnce")}
          </b>
        </p>
        <ul
          aria-label={t("authRecoveryCodesList")}
          className="m-0 grid list-none grid-cols-2 gap-x-6 gap-y-3 rounded-xl bg-muted p-4 font-mono text-foreground text-ui max-md:gap-x-3 max-md:text-meta"
        >
          {codes.map((code) => (
            <li key={code} className="select-all tracking-[.02em]">
              {code}
            </li>
          ))}
        </ul>
        <div className="flex flex-wrap gap-2">
          <Button
            variant="secondary"
            size="sm"
            onClick={() =>
              copyText(codes.join("\n")).then(
                () => toast.success(t("authRecoveryCodesCopied")),
                () => toast.error(t("authRecoveryCodesCopyFailed")),
              )
            }
          >
            <Copy aria-hidden />
            {t("commonCopy")}
          </Button>
          <Button
            variant="secondary"
            size="sm"
            onClick={() => downloadRecoveryCodes(t, codes)}
          >
            <Download aria-hidden />
            {t("authRecoveryCodesDownload")}
          </Button>
          <Button
            variant="secondary"
            size="sm"
            onClick={() => printRecoveryCodes(t, codes)}
          >
            <Printer aria-hidden />
            {t("authRecoveryCodesPrint")}
          </Button>
        </div>
        <label
          htmlFor={checkId}
          className="flex cursor-pointer items-center gap-2.5 text-ui"
        >
          <Checkbox
            id={checkId}
            checked={isSaved}
            onCheckedChange={(checked) => setIsSaved(checked === true)}
          />
          {t("authRecoveryCodesSaved")}
        </label>
      </DialogBody>
      <DialogFooter>
        <Button disabled={!isSaved} onClick={onDone}>
          {t("commonDone")}
        </Button>
      </DialogFooter>
    </>
  );
}
