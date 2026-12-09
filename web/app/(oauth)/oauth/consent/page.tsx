"use client";

import { Check, Eye, LoaderCircle, SquarePen, X } from "lucide-react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useTranslations } from "next-intl";
import * as React from "react";
import { Button } from "@/components/ui/button";
import {
  AuthHeading,
  AuthStatusScreen,
} from "@/features/auth/components/auth-parts";
import { AuthShell } from "@/features/auth/components/auth-shell";
import {
  type ConsentDetails,
  consentRequestOf,
  fetchConsent,
} from "@/features/oauth/consent";

/** The page that asks whether to let an app connect to the account. */
export default function OAuthConsentPage() {
  const t = useTranslations();
  const searchParams = useSearchParams();
  const request = consentRequestOf({
    consentId: searchParams.get("consent_id"),
    error: searchParams.get("error"),
  });
  // The effect runs once per address: the id is a string, not an object,
  // so resolving the details cannot retrigger itself.
  const consentId = request.kind === "ready" ? request.consentId : null;

  // Ready only once the server has confirmed the request is still pending.
  const [details, setDetails] = React.useState<ConsentDetails | null>(null);
  const [unavailable, setUnavailable] = React.useState(false);
  React.useEffect(() => {
    if (!consentId) return;
    let active = true;
    fetchConsent(consentId).then((result) => {
      if (!active) return;
      if (result) setDetails(result);
      else setUnavailable(true);
    });
    return () => {
      active = false;
    };
  }, [consentId]);

  let inner: React.ReactNode;

  if (request.kind === "ready" && details) {
    const Icon = details.canEdit ? SquarePen : Eye;
    inner = (
      <>
        <AuthHeading
          title={t("oauthConsentTitle", { client: details.clientName })}
          sub={t("oauthConsentSubtitle", { client: details.clientName })}
        />
        <div className="grid gap-2">
          <p className="m-0 text-muted-foreground text-ui">
            {t("oauthConsentAccessLabel")}
          </p>
          <div className="flex items-center gap-2.5 rounded-lg bg-muted p-3 text-control">
            <Icon aria-hidden className="size-4 text-muted-foreground" />
            <span>
              {details.canEdit
                ? t("oauthConsentReadWrite")
                : t("oauthConsentReadOnly")}
            </span>
          </div>
        </div>
        {/* A native form: the server answers with the redirect to the app,
             so the browser leaves for the client's address without script. */}
        <form
          method="post"
          action="/api/oauth/authorize"
          className="grid gap-2"
        >
          <input type="hidden" name="consent_id" value={consentId ?? ""} />
          <Button
            type="submit"
            name="decision"
            value="approve"
            size="lg"
            className="w-full"
          >
            <Check aria-hidden />
            {t("oauthConsentAllow")}
          </Button>
          <Button
            type="submit"
            name="decision"
            value="deny"
            size="lg"
            variant="secondary"
            className="w-full"
          >
            <X aria-hidden />
            {t("oauthConsentDeny")}
          </Button>
        </form>
      </>
    );
  } else if (request.kind === "ready" && !unavailable) {
    inner = (
      <p
        role="status"
        className="m-0 mt-3.5 flex items-center gap-2.5 text-lead text-muted-foreground [&_svg]:size-4.5"
      >
        <LoaderCircle aria-hidden className="animate-spin" />
        {t("oauthConsentChecking")}
      </p>
    );
  } else {
    // The request arrived too late, was answered already, or nothing is
    // pending for this address.
    inner = (
      <AuthStatusScreen
        illustration="callback"
        title={t("oauthConsentExpiredTitle")}
        text={t("oauthConsentExpiredText")}
      >
        <Button size="lg" variant="secondary" className="w-full" asChild>
          <Link href="/notes">
            <span>{t("oauthConsentGoToNotes")}</span>
          </Link>
        </Button>
      </AuthStatusScreen>
    );
  }

  return <AuthShell>{inner}</AuthShell>;
}
