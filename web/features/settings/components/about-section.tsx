"use client";

import { ExternalLink } from "lucide-react";
import { useTranslations } from "next-intl";
import type * as React from "react";
import { AnchorLogo } from "@/components/layout/anchor-logo";
import { Button } from "@/components/ui/button";
import { PROJECT_LINKS } from "@/lib/project-links";
import { Row, RowText, Section } from "./settings-blocks";

export function AboutSection() {
  const t = useTranslations();
  return (
    <Section id="about" title={t("settingsAbout")}>
      <Row>
        <div className="flex items-center gap-3">
          <AnchorLogo className="size-10 rounded-md shadow-edge" />
          <div className="grid">
            <b className="font-semibold text-ui">
              {t("settingsAppVersion", {
                version: process.env.NEXT_PUBLIC_APP_VERSION ?? "",
              })}
            </b>
            <span className="text-meta text-muted-foreground">
              {t("settingsTagline")}
            </span>
          </div>
        </div>
      </Row>
      <Row>
        <RowText
          title={t("settingsPhoneApps")}
          text={t("settingsPhoneAppsHelp")}
        />
        <div className="flex flex-wrap gap-2">
          <StoreLink href={PROJECT_LINKS.googlePlay}>
            {t("settingsGooglePlay")}
          </StoreLink>
          <StoreLink href={PROJECT_LINKS.appStore}>
            {t("settingsAppStore")}
          </StoreLink>
        </div>
      </Row>
      <LinkRow
        href={PROJECT_LINKS.github}
        title={t("settingsGitHub")}
        text={t("settingsGitHubHelp")}
      />
      <LinkRow
        href={PROJECT_LINKS.discord}
        title={t("settingsDiscord")}
        text={t("settingsDiscordHelp")}
      />
    </Section>
  );
}

function StoreLink({
  href,
  children,
}: {
  href: string;
  children: React.ReactNode;
}) {
  const t = useTranslations();
  return (
    <Button variant="secondary" asChild>
      <a href={href} target="_blank" rel="noopener noreferrer">
        {children}
        <span className="sr-only"> {t("uiOpensInNewTab")}</span>
        <ExternalLink aria-hidden className="text-muted-foreground" />
      </a>
    </Button>
  );
}

/** A whole row that opens [href] in a new tab. */
function LinkRow({
  href,
  title,
  text,
}: {
  href: string;
  title: string;
  text: string;
}) {
  const t = useTranslations();
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      className="group relative flex min-w-0 items-center gap-4 px-5 py-4 text-inherit no-underline transition-colors duration-(--duration-hover) last:rounded-b-2xl hover:bg-foreground/3 focus-visible:outline-offset-[-2px] max-md:p-3.5"
    >
      <RowText
        title={
          <>
            {title}
            <span className="sr-only"> {t("uiOpensInNewTab")}</span>
          </>
        }
        text={text}
      />
      <ExternalLink
        aria-hidden
        className="size-4 shrink-0 text-muted-foreground transition-colors duration-(--duration-hover) group-hover:text-foreground"
      />
    </a>
  );
}
