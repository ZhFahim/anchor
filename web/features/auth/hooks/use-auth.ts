"use client";

import { useMutation, useQuery } from "@tanstack/react-query";
import { HTTPError } from "ky";
import { useTranslations } from "next-intl";
import { useCallback } from "react";
import { toast } from "@/components/ui/toast";
import { firstName } from "@/lib/utils";
import {
  getMe,
  getRegistrationMode,
  login as loginApi,
  loginWithTwoFactor,
  register as registerApi,
  revokeRefreshToken,
} from "../api";
import {
  clearAccessToken,
  clearRefreshToken,
  getRefreshToken,
  hasAccessToken,
  useAuthStore,
} from "../store";
import type {
  LoginCredentials,
  RegisterCredentials,
  Session,
  TwoFactorLoginDto,
} from "../types";

async function initialize() {
  const { isInitialized, setUser, setInitialized, setUnreachable, logout } =
    useAuthStore.getState();
  if (isInitialized) return;

  if (!hasAccessToken()) {
    logout();
    return;
  }

  try {
    const user = await getMe();
    setUnreachable(false);
    setUser(user);
    setInitialized(true);
  } catch (error) {
    if (
      error instanceof HTTPError &&
      (error.response.status === 401 || error.response.status === 403)
    )
      logout();
    else setUnreachable(true);
  }
}

export function useAuth() {
  const {
    user,
    isAuthenticated,
    isInitialized,
    unreachable,
    logout: clearAuth,
  } = useAuthStore();

  const logout = useCallback(async () => {
    let providerSignOutUrl: string | undefined;
    try {
      const result = await revokeRefreshToken(getRefreshToken());
      providerSignOutUrl = result.providerSignOut?.url;
    } catch {
      // Sign out locally anyway.
    }
    if (providerSignOutUrl) {
      // The store stays as it is until the provider's page replaces this one.
      clearAccessToken();
      clearRefreshToken();
      useAuthStore.persist.clearStorage();
      window.location.assign(providerSignOutUrl);
      return;
    }
    clearAuth({ hasSignedOut: true });
  }, [clearAuth]);

  return {
    user,
    isAuthenticated,
    isInitialized,
    unreachable,
    initialize,
    logout,
  };
}

export function useRegistrationMode() {
  return useQuery({
    queryKey: ["registration-mode"],
    queryFn: getRegistrationMode,
    retryOnMount: false,
  });
}

function useStartSession() {
  const t = useTranslations();
  const setAuth = useAuthStore((state) => state.setAuth);
  return (
    session: Session,
    greeting: "welcomeBack" | "welcome" = "welcomeBack",
  ) => {
    setAuth(session.user, session.access_token, session.refresh_token);
    const name = firstName(session.user.name);
    toast.success(
      greeting === "welcome"
        ? t("authWelcomeName", { app: t("appName"), name })
        : t("authWelcomeBackName", { name }),
    );
  };
}

export function useLogin() {
  const startSession = useStartSession();
  return useMutation({
    mutationFn: (credentials: LoginCredentials) => loginApi(credentials),
    onSuccess: (outcome) => {
      if (outcome.kind === "signedIn") startSession(outcome.session);
    },
  });
}

export function useTwoFactorLogin() {
  const startSession = useStartSession();
  return useMutation({
    mutationFn: (dto: TwoFactorLoginDto) => loginWithTwoFactor(dto),
    onSuccess: (session) => startSession(session),
  });
}

export function useRegister() {
  const startSession = useStartSession();
  return useMutation({
    mutationFn: (credentials: RegisterCredentials) => registerApi(credentials),
    onSuccess: (outcome) => {
      if (outcome.kind === "signedIn") startSession(outcome.session, "welcome");
    },
  });
}
