"use client";

import type { ReactNode } from "react";
import { AuthGuard, AuthShell } from "@/features/auth";

/** Pages an outside app sends a signed-in person to. */
export default function ConnectLayout({ children }: { children: ReactNode }) {
  return (
    <AuthGuard>
      <AuthShell>{children}</AuthShell>
    </AuthGuard>
  );
}
