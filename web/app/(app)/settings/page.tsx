"use client";

import { useTranslations } from "next-intl";
import { AppPage, PageTitle } from "@/components/layout/app-page";
import { AiAppsSection } from "@/features/ai-apps";
import {
  AboutSection,
  ApiTokenSection,
  AppearanceSection,
  DeleteAccountSection,
  EditorSection,
  ImportExportSection,
  PasswordSection,
  ProfileSection,
  SettingsNav,
  TwoFactorSection,
} from "@/features/settings";

export default function SettingsPage() {
  const t = useTranslations();
  return (
    <AppPage
      title={<PageTitle>{t("settingsTitle")}</PageTitle>}
      scrollKey="settings"
    >
      <div className="grid grid-cols-[176px_minmax(0,640px)] items-start gap-10 pt-1 max-md:grid-cols-[minmax(0,1fr)] max-md:gap-5">
        <SettingsNav />
        <div className="grid min-w-0 gap-8">
          <ProfileSection />
          <AppearanceSection />
          <EditorSection />
          <ApiTokenSection />
          <AiAppsSection />
          <ImportExportSection />
          <PasswordSection />
          <TwoFactorSection />
          <DeleteAccountSection />
          <AboutSection />
        </div>
      </div>
    </AppPage>
  );
}
