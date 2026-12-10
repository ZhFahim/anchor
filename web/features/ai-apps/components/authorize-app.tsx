"use client";

import { useMutation, useQuery } from "@tanstack/react-query";
import { HTTPError } from "ky";
import { Eye, PencilLine } from "lucide-react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useTranslations } from "next-intl";
import * as React from "react";
import { Button } from "@/components/ui/button";
import { LoadFailedRow } from "@/components/ui/empty-state";
import { RadioCards } from "@/components/ui/radio-cards";
import { Skeleton } from "@/components/ui/skeleton";
import {
  AuthHeading,
  AuthMessage,
  AuthStatusScreen,
} from "@/features/auth/components/auth-parts";
import { useAuthStore } from "@/features/auth/store";
import { errorCodeOf } from "@/lib/api/error-code";
import { useRetry } from "@/lib/hooks/use-retry";
import { answerAuthorization, getAuthorizationDetails } from "../api";
import {
  isSafeReturnAddress,
  isWebAddress,
  readAuthorizationRequest,
} from "../authorization-request";
import type { TokenAccess } from "../types";

function Fact({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex items-baseline justify-between gap-4 px-3.5 py-2.5">
      <dt className="flex-none text-meta text-muted-foreground">{label}</dt>
      <dd className="m-0 min-w-0 wrap-anywhere text-right font-medium text-control">
        {value}
      </dd>
    </div>
  );
}

function BackToNotes() {
  const t = useTranslations();
  return (
    <Button size="lg" variant="secondary" className="w-full" asChild>
      <Link href="/notes">{t("connectGoToNotes")}</Link>
    </Button>
  );
}

/** The page an AI app sends the person to, to ask for access to their notes. */
export function AuthorizeApp() {
  const t = useTranslations();
  const searchParams = useSearchParams();
  const user = useAuthStore((state) => state.user);
  const request = React.useMemo(
    () => readAuthorizationRequest(new URLSearchParams(searchParams)),
    [searchParams],
  );
  const [access, setAccess] = React.useState<TokenAccess>("readWrite");
  const [answered, setAnswered] = React.useState<"allowed" | "refused" | null>(
    null,
  );

  // Signing in can lead a framed page here without a new page load, past the
  // header that forbids framing.
  const isFramed = typeof window !== "undefined" && window.self !== window.top;

  const details = useQuery({
    queryKey: ["ai-apps", "authorization", request],
    queryFn: () => getAuthorizationDetails(request!),
    enabled: !!request && !isFramed,
    retry: (count, error) => !(error instanceof HTTPError) && count < 2,
    staleTime: Number.POSITIVE_INFINITY,
  });
  const detailsRetry = useRetry(details.refetch);

  const answer = useMutation({
    mutationFn: async (isAllowed: boolean) => {
      const { redirectTo } = await answerAuthorization(request!, {
        isAllowed,
        access: details.data?.canEdit ? access : "readOnly",
      });
      if (!isSafeReturnAddress(redirectTo)) throw new Error("Unsafe address");
      return redirectTo;
    },
    onSuccess: (redirectTo, isAllowed) => {
      // An app link opens the app and leaves this page where it is.
      if (!isWebAddress(redirectTo))
        setAnswered(isAllowed ? "allowed" : "refused");
      window.location.assign(redirectTo);
    },
  });

  const refusal = errorCodeOf(details.error ?? answer.error);
  if (refusal === "MCP_DISABLED")
    return (
      <AuthStatusScreen
        illustration="closed"
        title={t("connectOffTitle")}
        text={t("connectOffText")}
      >
        <BackToNotes />
      </AuthStatusScreen>
    );
  if (!request || isFramed || refusal === "OAUTH_REQUEST_INVALID")
    return (
      <AuthStatusScreen
        illustration="callback"
        title={t("connectInvalidTitle")}
        text={t("connectInvalidText")}
      >
        <BackToNotes />
      </AuthStatusScreen>
    );

  if (details.isError || detailsRetry.isRetrying)
    return (
      <>
        <AuthHeading title={t("connectLoadFailedTitle")} />
        <LoadFailedRow
          message={t("uiLoadFailedText")}
          onRetry={detailsRetry.retry}
          isRetrying={detailsRetry.isRetrying}
        />
      </>
    );

  if (!details.data)
    return (
      <div className="mt-3.5 grid gap-3" aria-busy="true">
        <Skeleton className="h-9 w-3/4" />
        <Skeleton className="h-4 w-full" />
        <Skeleton className="h-22 w-full rounded-xl" />
        <Skeleton className="h-11 w-full rounded-field" />
      </div>
    );

  const app = {
    app: details.data.appName,
    hasName: details.data.appName ? "yes" : "no",
  };

  if (answered === "allowed")
    return (
      <AuthStatusScreen
        illustration="note"
        title={t("connectDoneTitle", app)}
        text={t("connectDoneText")}
      >
        <BackToNotes />
      </AuthStatusScreen>
    );
  if (answered === "refused")
    return (
      <AuthStatusScreen
        illustration="closed"
        title={t("connectRefusedTitle")}
        text={t("connectRefusedText")}
      >
        <BackToNotes />
      </AuthStatusScreen>
    );

  const isBusy = answer.isPending || answer.isSuccess;
  return (
    <>
      <AuthHeading
        title={t("connectTitle", app)}
        sub={t("connectSubtitle", { ...app, anchor: t("appName") })}
      />
      <dl className="m-0 grid rounded-xl shadow-[inset_0_0_0_1px_var(--border)] [&>*+*]:border-border/55 [&>*+*]:border-t">
        {user && <Fact label={t("connectSignedInAs")} value={user.email} />}
        <Fact label={t("connectReturnsTo")} value={details.data.returnsTo} />
      </dl>
      {details.data.canEdit ? (
        <RadioCards
          aria-label={t("connectAccess")}
          value={access}
          onValueChange={setAccess}
          className="grid-cols-1"
          options={[
            {
              value: "readWrite",
              label: t("connectAccessEdit"),
              icon: <PencilLine />,
              description: t("connectAccessEditHelp"),
              disabled: isBusy,
            },
            {
              value: "readOnly",
              label: t("connectAccessRead"),
              icon: <Eye />,
              description: t("connectAccessReadHelp"),
              disabled: isBusy,
            },
          ]}
        />
      ) : (
        <AuthMessage tone="info">{t("connectReadOnlyNote")}</AuthMessage>
      )}
      {answer.isError && <AuthMessage>{t("connectAnswerFailed")}</AuthMessage>}
      <div className="grid gap-2">
        <Button
          size="lg"
          className="w-full"
          onClick={() => answer.mutate(true)}
          busy={isBusy && answer.variables === true && t("connectAllowing")}
          disabled={isBusy && answer.variables === false}
        >
          {t("connectAllow")}
        </Button>
        <Button
          size="lg"
          variant="quiet"
          className="w-full"
          onClick={() => answer.mutate(false)}
          disabled={isBusy}
        >
          {t("commonCancel")}
        </Button>
      </div>
      <p className="m-0 text-muted-foreground text-small">
        {t("connectFootnote")}
      </p>
    </>
  );
}
