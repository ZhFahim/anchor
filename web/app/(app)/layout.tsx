"use client";

import type { ReactNode } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { AuthGuard } from "@/features/auth";
import { useWebMcp } from "@/features/webmcp";

export default function AppLayout({ children }: { children: ReactNode }) {
  useWebMcp();
  return (
    <AuthGuard>
      <AppShell>{children}</AppShell>
    </AuthGuard>
  );
}
