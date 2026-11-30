"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useTranslations } from "next-intl";
import { LoadFailedRow } from "@/components/ui/empty-state";
import { Skeleton } from "@/components/ui/skeleton";
import { Switch } from "@/components/ui/switch";
import { toast } from "@/components/ui/toast";
import {
  Row,
  RowText,
  SaveStatus,
  SectionHeader,
  useSaveStatus,
} from "@/features/settings/components/settings-blocks";
import { useRetry } from "@/lib/hooks/use-retry";
import { getMcpSettings, updateMcpSettings } from "../api";
import { adminKeys } from "../queries";
import { LockNote } from "./admin-parts";

const code = (chunks: React.ReactNode) => <code>{chunks}</code>;

export function McpSettings({ hidden }: { hidden?: boolean }) {
  const t = useTranslations();
  const queryClient = useQueryClient();
  const settings = useQuery({
    queryKey: adminKeys.mcp,
    queryFn: getMcpSettings,
  });
  const retry = useRetry(settings.refetch);
  const [saveState, setSaveState] = useSaveStatus();
  const locked = !!settings.data?.isLocked;

  const toggle = useMutation({
    mutationFn: (enabled: boolean) => updateMcpSettings({ enabled }),
    onSuccess: (res) => {
      queryClient.setQueryData(adminKeys.mcp, res);
      setSaveState("saved");
      toast.success(t("adminMcpSaved"));
    },
    onError: (_, enabled) => {
      setSaveState("failed");
      toast.error(t("adminMcpSaveFailed"), {
        retry: () => toggle.mutate(enabled),
      });
    },
  });

  return (
    <section hidden={hidden} className="grid gap-2.5">
      <SectionHeader
        title={t("adminMcpTitle")}
        description={t("adminMcpHelp")}
        saved={<SaveStatus state={saveState} />}
      />
      {locked && (
        <LockNote>
          {t.rich("adminMcpLocked", { variable: "MCP_ENABLED", code })}
        </LockNote>
      )}
      {(settings.isError && !settings.data) || retry.isRetrying ? (
        <LoadFailedRow
          message={t("adminMcpLoadFailed")}
          onRetry={retry.retry}
          isRetrying={retry.isRetrying}
        />
      ) : settings.isLoading ? (
        <Skeleton className="h-16 w-full rounded-2xl" />
      ) : (
        <div className="rounded-2xl bg-card shadow-[0_0_0_1px_color-mix(in_srgb,var(--border)_60%,transparent),var(--sh-xs)]">
          <Row>
            <RowText
              title={t("adminMcpLabel")}
              text={settings.data?.enabled ? t("adminMcpOn") : t("adminMcpOff")}
            />
            <Switch
              checked={settings.data?.enabled ?? false}
              aria-label={t("adminMcpLabel")}
              disabled={toggle.isPending || locked}
              onCheckedChange={(on) => toggle.mutate(on)}
            />
          </Row>
        </div>
      )}
    </section>
  );
}
