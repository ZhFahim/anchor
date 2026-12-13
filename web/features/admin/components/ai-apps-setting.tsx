"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useTranslations } from "next-intl";
import { LoadFailedRow } from "@/components/ui/empty-state";
import { Skeleton } from "@/components/ui/skeleton";
import { Switch } from "@/components/ui/switch";
import { toast } from "@/components/ui/toast";
import { aiAppsKeys } from "@/features/ai-apps/hooks/use-ai-apps";
import {
  Row,
  RowText,
  SaveStatus,
  SectionHeader,
  useSaveStatus,
} from "@/features/settings/components/settings-blocks";
import { useRetry } from "@/lib/hooks/use-retry";
import { getAiAppsSettings, updateAiAppsSettings } from "../api";
import { adminKeys } from "../queries";
import type { AiAppsSettings } from "../types";
import { cardClass, LockNote } from "./admin-parts";

const code = (chunks: React.ReactNode) => <code>{chunks}</code>;

export function AiAppsSetting({ isHidden }: { isHidden?: boolean }) {
  const t = useTranslations();
  const queryClient = useQueryClient();
  const settings = useQuery({
    queryKey: adminKeys.aiApps,
    queryFn: getAiAppsSettings,
  });
  const retry = useRetry(settings.refetch);
  const [saveState, setSaveState] = useSaveStatus();
  const isLocked = !!settings.data?.isLocked;
  const isOn = settings.data?.enabled ?? false;

  const save = useMutation({
    mutationFn: (enabled: boolean) => updateAiAppsSettings({ enabled }),
    onMutate: (enabled) => {
      const before = queryClient.getQueryData<AiAppsSettings>(adminKeys.aiApps);
      queryClient.setQueryData<AiAppsSettings>(adminKeys.aiApps, (prev) =>
        prev ? { ...prev, enabled } : prev,
      );
      return { before };
    },
    onSuccess: (saved) => {
      queryClient.setQueryData(adminKeys.aiApps, saved);
      queryClient.invalidateQueries({ queryKey: aiAppsKeys.status });
      setSaveState("saved");
    },
    onError: (_, enabled, context) => {
      queryClient.setQueryData(adminKeys.aiApps, context?.before);
      toast.error(t("adminAiAppsChangeFailed"), {
        retry: () => save.mutate(enabled),
      });
    },
  });

  return (
    <section hidden={isHidden} className="grid gap-2.5">
      <SectionHeader
        title={t("adminAiApps")}
        description={t("adminAiAppsHelp")}
        saved={<SaveStatus state={saveState} />}
      />
      {isLocked && (
        <LockNote>
          {t.rich("adminAiAppsLocked", { variable: "MCP_ENABLED", code })}
        </LockNote>
      )}
      {(settings.isError && !settings.data) || retry.isRetrying ? (
        <LoadFailedRow
          message={t("adminAiAppsLoadFailed")}
          onRetry={retry.retry}
          isRetrying={retry.isRetrying}
        />
      ) : settings.isLoading ? (
        <Skeleton className="h-16 w-full rounded-2xl" />
      ) : (
        <div className={cardClass}>
          <Row>
            <RowText
              title={t("adminAiAppsAllow")}
              text={t(isOn ? "adminAiAppsOn" : "adminAiAppsOff")}
            />
            <Switch
              checked={isOn}
              aria-label={t("adminAiAppsAllow")}
              disabled={isLocked}
              onCheckedChange={(enabled) => save.mutate(enabled)}
            />
          </Row>
        </div>
      )}
    </section>
  );
}
