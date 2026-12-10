"use client";

import {
  HardDriveDownload,
  Info,
  KeyRound,
  Lock,
  PencilLine,
  ShieldCheck,
  Sparkles,
  SunMoon,
  Trash2,
  UserRound,
} from "lucide-react";
import { useTranslations } from "next-intl";
import * as React from "react";
import { useAiApps } from "@/features/ai-apps/hooks/use-ai-apps";
import { glidePill, prefersReducedMotion } from "@/lib/motion";
import { onUserScroll } from "@/lib/user-scroll";
import { useTwoFactor } from "../hooks/use-two-factor";

const SECTIONS = [
  { id: "profile", labelKey: "settingsProfile", icon: UserRound },
  { id: "appearance", labelKey: "settingsAppearance", icon: SunMoon },
  { id: "editor", labelKey: "settingsEditor", icon: PencilLine },
  { id: "token", labelKey: "settingsApiToken", icon: KeyRound },
  { id: "ai-apps", labelKey: "settingsAiApps", icon: Sparkles },
  { id: "data", labelKey: "settingsImportExport", icon: HardDriveDownload },
  { id: "password", labelKey: "settingsPassword", icon: Lock },
  { id: "two-factor", labelKey: "settingsTwoFactorShort", icon: ShieldCheck },
  { id: "delete-account", labelKey: "settingsDeleteAccount", icon: Trash2 },
  { id: "about", labelKey: "settingsAbout", icon: Info },
] as const;

export function SettingsNav() {
  const t = useTranslations();
  const { isHidden: isTwoFactorHidden } = useTwoFactor();
  const { isEnabled: hasAiApps } = useAiApps();
  const sections = React.useMemo(
    () =>
      SECTIONS.filter(
        (section) =>
          (section.id !== "two-factor" || !isTwoFactorHidden) &&
          (section.id !== "ai-apps" || hasAiApps),
      ),
    [isTwoFactorHidden, hasAiApps],
  );
  const [activeSection, setActiveSection] = React.useState<string>(
    SECTIONS[0].id,
  );
  const activeSectionRef = React.useRef<string>(SECTIONS[0].id);
  const isClickedSectionHeldRef = React.useRef(false);

  const highlight = React.useCallback((id: string) => {
    const prev = activeSectionRef.current;
    if (prev === id) return;
    activeSectionRef.current = id;
    const nav = document.querySelector<HTMLElement>("[data-settings-nav]");
    const from = nav?.querySelector<HTMLElement>(`[data-go="${prev}"]`);
    const to = nav?.querySelector<HTMLElement>(`[data-go="${id}"]`);
    if (nav && from && to && window.matchMedia("(width >= 768px)").matches)
      glidePill(nav, from, to, "rounded-md bg-foreground/6");
    setActiveSection(id);
  }, []);

  React.useEffect(() => {
    const scroller = document.querySelector<HTMLElement>(
      `[data-slot="page-scroll"]`,
    );
    if (!scroller) return;
    const onScroll = () => {
      if (isClickedSectionHeldRef.current) return;
      const scrollerTop = scroller.getBoundingClientRect().top;
      let inView: string = sections[0].id;
      for (const section of sections) {
        const sectionEl = document.getElementById(`set-${section.id}`);
        if (
          sectionEl &&
          sectionEl.getBoundingClientRect().top - scrollerTop < 120
        )
          inView = section.id;
      }
      if (
        scroller.scrollTop + scroller.clientHeight >=
        scroller.scrollHeight - 4
      )
        inView = sections[sections.length - 1].id;
      highlight(inView);
    };
    scroller.addEventListener("scroll", onScroll, { passive: true });
    const stopWatching = onUserScroll(
      scroller,
      () => {
        isClickedSectionHeldRef.current = false;
      },
      "[data-settings-nav]",
    );
    return () => {
      scroller.removeEventListener("scroll", onScroll);
      stopWatching();
    };
  }, [highlight, sections]);

  return (
    <nav
      data-settings-nav
      aria-label={t("settingsSections")}
      className="sticky top-20 isolate grid gap-px max-md:static max-md:-mx-gutter-phone max-md:flex max-md:gap-1.5 max-md:overflow-x-auto max-md:px-gutter-phone max-md:scrollbar-none"
    >
      {sections.map((section) => (
        <a
          key={section.id}
          href={`#set-${section.id}`}
          data-go={section.id}
          aria-current={activeSection === section.id ? "location" : undefined}
          onClick={(e) => {
            e.preventDefault();
            isClickedSectionHeldRef.current = true;
            highlight(section.id);
            document.getElementById(`set-${section.id}`)?.scrollIntoView({
              behavior: prefersReducedMotion() ? "auto" : "smooth",
              block: "start",
            });
          }}
          className="relative flex h-8.5 items-center gap-2.5 rounded-md px-2.5 font-medium text-muted-foreground text-ui no-underline hover:bg-foreground/6 hover:text-foreground aria-[current=location]:bg-foreground/6 aria-[current=location]:font-semibold aria-[current=location]:text-foreground max-md:h-8 max-md:flex-none max-md:rounded-pill max-md:bg-muted max-md:px-3 [&>svg]:size-4 aria-[current=location]:[&>svg]:text-accent-strong max-md:[&>svg]:hidden"
        >
          <section.icon aria-hidden />
          {t(section.labelKey)}
        </a>
      ))}
    </nav>
  );
}
