"use client";

import type { ReactNode } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { AuthGuard } from "@/features/auth";
import { WebMcpRegistrar } from "@/features/webmcp";

export default function AppLayout({ children }: { children: ReactNode }) {
  return (
    <AuthGuard>
      <WebMcpRegistrar />
      <AppShell>{children}</AppShell>
    </AuthGuard>
  );
}
