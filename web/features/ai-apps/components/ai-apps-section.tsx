"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Copy, Link2 } from "lucide-react";
import { useLocale, useTranslations } from "next-intl";
import * as React from "react";
import { Button } from "@/components/ui/button";
import { ConfirmationDialog } from "@/components/ui/confirmation-dialog";
import { LoadFailedRow } from "@/components/ui/empty-state";
import { FieldDescription } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { Skeleton } from "@/components/ui/skeleton";
import { toast } from "@/components/ui/toast";
import { Tip } from "@/components/ui/tooltip";
import {
  Row,
  RowText,
  Section,
} from "@/features/settings/components/settings-blocks";
import { copyText } from "@/lib/clipboard";
import { formatShortDate } from "@/lib/dates";
import { useRetry } from "@/lib/hooks/use-retry";
import { disconnectApp, getConnectedApps } from "../api";
import { aiAppsKeys, useAiApps } from "../hooks/use-ai-apps";
import type { ConnectedApp } from "../types";

export function AiAppsSection() {
  const t = useTranslations();
  const locale = useLocale();
  const queryClient = useQueryClient();
  const { status, isEnabled } = useAiApps();
  const apps = useQuery({
    queryKey: aiAppsKeys.connected,
    queryFn: getConnectedApps,
    enabled: isEnabled,
  });
  const appsRetry = useRetry(apps.refetch);
  const [leaving, setLeaving] = React.useState<ConnectedApp | null>(null);
  const nameOf = (app: ConnectedApp) => app.appName || t("aiAppsUnnamed");

  const disconnect = useMutation({
    mutationFn: (app: ConnectedApp) => disconnectApp(app.id),
    onSuccess: (_, app) => {
      queryClient.setQueryData<ConnectedApp[]>(aiAppsKeys.connected, (prev) =>
        prev?.filter((other) => other.id !== app.id),
      );
      setLeaving(null);
      toast.success(t("aiAppsDisconnected", { app: nameOf(app) }));
    },
    onError: (_, app) =>
      toast.error(t("aiAppsDisconnectFailed", { app: nameOf(app) }), {
        retry: () => disconnect.mutate(app),
      }),
  });

  if (!isEnabled || !status.data) return null;

  const { url } = status.data;
  const isElsewhere = !url.startsWith(`${window.location.origin}/`);

  const copy = () =>
    copyText(url).then(
      () => toast.success(t("aiAppsAddressCopied")),
      () => toast.error(t("aiAppsAddressCopyFailed")),
    );

  // Each fact stays on one line, so a date never breaks on a phone.
  const factsOf = (app: ConnectedApp) =>
    [
      t(app.access === "readWrite" ? "aiAppsCanEdit" : "aiAppsCanRead"),
      t("aiAppsConnectedOn", {
        date: formatShortDate(new Date(app.createdAt), locale),
      }),
      app.lastUsedAt
        ? t("aiAppsLastUsed", {
            date: formatShortDate(new Date(app.lastUsedAt), locale),
          })
        : t("aiAppsNeverUsed"),
    ].map((fact, index) => (
      <React.Fragment key={fact}>
        {index > 0 && " · "}
        <span className="whitespace-nowrap">{fact}</span>
      </React.Fragment>
    ));

  return (
    <Section
      id="ai-apps"
      title={t("settingsAiApps")}
      description={t("settingsAiAppsHelp")}
    >
      <Row className="grid gap-3">
        <Input
          readOnly
          mono
          aria-label={t("aiAppsAddress")}
          value={url}
          icon={<Link2 aria-hidden />}
          end={
            <span className="-mr-1.5 flex">
              <Tip label={t("aiAppsCopyAddress")}>
                <button
                  type="button"
                  aria-label={t("aiAppsCopyAddress")}
                  onClick={copy}
                  className="grid size-7 cursor-pointer place-items-center rounded-sm border-0 bg-transparent text-muted-foreground hover:bg-foreground/6 hover:text-foreground [&_svg]:size-4"
                >
                  <Copy aria-hidden />
                </button>
              </Tip>
            </span>
          }
        />
        <FieldDescription>
          {t(isElsewhere ? "aiAppsAddressElsewhere" : "aiAppsAddressHelp")}
        </FieldDescription>
      </Row>
      {apps.isError || appsRetry.isRetrying ? (
        <Row>
          <LoadFailedRow
            className="flex-1"
            message={t("aiAppsLoadFailed")}
            onRetry={appsRetry.retry}
            isRetrying={appsRetry.isRetrying}
          />
        </Row>
      ) : apps.isLoading ? (
        <Row className="grid gap-2" aria-busy="true">
          <Skeleton className="h-4 w-1/3" />
          <Skeleton className="h-3 w-2/3" />
        </Row>
      ) : apps.data?.length ? (
        apps.data.map((app) => (
          <Row key={app.id}>
            <RowText title={nameOf(app)} text={factsOf(app)} />
            <Button variant="danger" onClick={() => setLeaving(app)}>
              {t("aiAppsDisconnect")}
            </Button>
          </Row>
        ))
      ) : (
        <Row>
          <RowText title={t("aiAppsNone")} text={t("aiAppsNoneHelp")} />
        </Row>
      )}
      <ConfirmationDialog
        open={leaving !== null}
        onOpenChange={(open) => !open && setLeaving(null)}
        title={t("aiAppsDisconnectTitle", {
          app: leaving ? nameOf(leaving) : "",
        })}
        description={t("aiAppsDisconnectText", {
          app: leaving ? nameOf(leaving) : "",
        })}
        confirmLabel={t("aiAppsDisconnect")}
        busyLabel={t("aiAppsDisconnecting")}
        variant="destructive"
        isPending={disconnect.isPending}
        onConfirm={() => leaving && disconnect.mutate(leaving)}
      />
    </Section>
  );
}
