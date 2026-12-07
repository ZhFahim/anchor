"use client";

import { ChevronRight, Smartphone } from "lucide-react";
import { useTranslations } from "next-intl";
import * as React from "react";
import { toast } from "@/components/ui/toast";
import { firstName } from "@/lib/utils";
import { useAuthStore } from "../store";
import type { EnrollMethods, Session } from "../types";
import { AuthHeading, AuthMessage, linkButtonClass } from "./auth-parts";
import { TwoFactorDialog, type TwoFactorTask } from "./two-factor-dialog";

function MethodCard({
  icon,
  title,
  text,
  onClick,
}: {
  icon: React.ReactNode;
  title: string;
  text: string;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className="flex w-full cursor-pointer items-center gap-3.5 rounded-xl border-0 bg-card p-3.5 text-left text-foreground shadow-[inset_0_0_0_1px_var(--border)] transition-shadow duration-(--duration-hover) hover:shadow-[inset_0_0_0_1px_color-mix(in_srgb,var(--muted-foreground)_55%,var(--border))] focus-visible:shadow-[inset_0_0_0_2px_var(--ring)]"
    >
      <span className="grid size-10 flex-none place-items-center rounded-lg bg-muted text-muted-foreground [&_svg]:size-5">
        {icon}
      </span>
      <span className="grid min-w-0 flex-1 gap-0.5">
        <b className="font-semibold text-ui">{title}</b>
        <span className="text-meta text-muted-foreground">{text}</span>
      </span>
      <ChevronRight
        aria-hidden
        className="size-4 flex-none text-muted-foreground"
      />
    </button>
  );
}

export function EnrollmentGate({
  challenge,
  methods,
  onLeave,
  onExpired,
}: {
  challenge: string;
  methods: EnrollMethods;
  onLeave: () => void;
  onExpired: () => void;
}) {
  const t = useTranslations();
  const setAuth = useAuthStore((state) => state.setAuth);
  const [task, setTask] = React.useState<TwoFactorTask | null>(null);

  const startSession = (session: Session) => {
    setAuth(session.user, session.access_token, session.refresh_token);
    toast.success(
      t("authWelcomeName", {
        app: t("appName"),
        name: firstName(session.user.name),
      }),
    );
  };

  return (
    <>
      <AuthHeading
        title={t("authEnrollTitle")}
        sub={t("authEnrollSubtitle", { app: t("appName") })}
      />
      {methods.totp ? (
        <MethodCard
          icon={<Smartphone aria-hidden />}
          title={t("settingsTwoFactorApp")}
          text={t("authEnrollAuthenticatorExamples")}
          onClick={() => setTask({ kind: "enroll", challenge })}
        />
      ) : (
        <AuthMessage>{t("authEnrollUnavailable")}</AuthMessage>
      )}
      <p className="m-0 text-center text-muted-foreground text-ui">
        {t.rich("authEnrollNotYou", {
          link: (chunks) => (
            <button type="button" className={linkButtonClass} onClick={onLeave}>
              {chunks}
            </button>
          ),
        })}
      </p>
      <TwoFactorDialog
        task={task}
        onClose={() => setTask(null)}
        onSignedIn={startSession}
        onExpired={onExpired}
      />
    </>
  );
}
