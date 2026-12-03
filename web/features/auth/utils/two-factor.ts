import { HTTPError } from "ky";
import type { Translate } from "@/i18n/translate";
import { errorBodyOf, errorCodeOf, errorParamsOf } from "@/lib/api/error-code";
import type {
  AuthResponse,
  EnrollMethods,
  RegisterOutcome,
  SignInOutcome,
} from "../types";

/* ------------------------------ sign-in bodies ----------------------------- */

const isMethods = (value: unknown): value is EnrollMethods =>
  !!value &&
  typeof value === "object" &&
  typeof (value as EnrollMethods).totp === "boolean";

/**
 * The server answers a sign-in that needs one more step with a code
 * (TWO_FACTOR_REQUIRED: a code to enter, TWO_FACTOR_SETUP_REQUIRED: a second
 * step to set up) and a challenge in the body. Anything else is a plain
 * refusal and stays an error.
 */
export function signInChallenge(body: {
  code?: unknown;
  challenge?: unknown;
  methods?: unknown;
}): Exclude<SignInOutcome, { kind: "signedIn" }> | null {
  if (typeof body.challenge !== "string" || !body.challenge) return null;
  if (body.code === "TWO_FACTOR_REQUIRED")
    return { kind: "codeRequired", challenge: body.challenge };
  if (body.code === "TWO_FACTOR_SETUP_REQUIRED")
    return {
      kind: "setupRequired",
      challenge: body.challenge,
      methods: isMethods(body.methods) ? body.methods : { totp: true },
    };
  return null;
}

export function signInChallengeOf(error: unknown) {
  return error instanceof HTTPError
    ? signInChallenge(errorBodyOf(error))
    : null;
}

/**
 * Runs a sign-in call: a password sign-in or the exchange after the OIDC
 * provider. Both answer with a session, or with a challenge for one more
 * step; any other refusal stays an error.
 */
export async function signInOutcomeOf(
  call: () => Promise<AuthResponse>,
): Promise<SignInOutcome> {
  try {
    const body = await call();
    if (!body.access_token || !body.refresh_token)
      throw new Error("The server sent no session");
    return {
      kind: "signedIn",
      session: {
        access_token: body.access_token,
        refresh_token: body.refresh_token,
        user: body.user,
      },
    };
  } catch (error) {
    const challenge = signInChallengeOf(error);
    if (challenge) return challenge;
    throw error;
  }
}

type RegisterBody = AuthResponse & {
  twoFactorSetupRequired?: boolean;
  challenge?: string;
  methods?: unknown;
};

/** A new account gets a session, a wait for approval, or a second step to set up. */
export function registerOutcome(body: RegisterBody): RegisterOutcome {
  if (body.access_token && body.refresh_token)
    return {
      kind: "signedIn",
      session: {
        access_token: body.access_token,
        refresh_token: body.refresh_token,
        user: body.user,
      },
    };
  if (body.twoFactorSetupRequired && body.challenge)
    return {
      kind: "setupRequired",
      challenge: body.challenge,
      methods: isMethods(body.methods) ? body.methods : { totp: true },
      user: body.user,
    };
  return { kind: "pending", message: body.message };
}

/* --------------------------------- failures -------------------------------- */

export type TwoFactorFailure =
  | { kind: "wrong-code"; recovery?: boolean }
  | { kind: "expired" }
  | { kind: "locked"; retryAfterSeconds: number }
  | { kind: "throttled" }
  | { kind: "wrong-password" }
  | { kind: "required-by-admin" }
  | { kind: "current-code-required" }
  | { kind: "setup-not-started" }
  | { kind: "unavailable" }
  | { kind: "network" }
  | { kind: "server" }
  | { kind: "other" };

/**
 * What went wrong when a code or a password was turned down. Read from the
 * server's error code, because the status for a wrong code differs between
 * the calls (401 when signing in, 400 when enrolling).
 */
export function twoFactorFailure(error: unknown): TwoFactorFailure {
  if (!(error instanceof HTTPError)) return { kind: "network" };
  const { status } = error.response;
  switch (errorCodeOf(error)) {
    case "TWO_FACTOR_LOCKED": {
      const seconds = Number(errorParamsOf(error).retryAfterSeconds);
      return Number.isFinite(seconds) && seconds > 0
        ? { kind: "locked", retryAfterSeconds: seconds }
        : { kind: "throttled" };
    }
    case "TWO_FACTOR_CHALLENGE_EXPIRED":
      return { kind: "expired" };
    case "TWO_FACTOR_CODE_INVALID":
      return { kind: "wrong-code" };
    case "TWO_FACTOR_RECOVERY_CODE_INVALID":
      return { kind: "wrong-code", recovery: true };
    case "TWO_FACTOR_CODE_MISSING":
      return { kind: "current-code-required" };
    case "TWO_FACTOR_REQUIRED_BY_ADMIN":
      return { kind: "required-by-admin" };
    case "CURRENT_PASSWORD_INCORRECT":
      return { kind: "wrong-password" };
    case "TWO_FACTOR_SETUP_NOT_STARTED":
      return { kind: "setup-not-started" };
    case "TWO_FACTOR_UNAVAILABLE":
    case "TWO_FACTOR_KEY_MISSING":
    case "TWO_FACTOR_PASSWORD_ACCOUNTS_ONLY":
      return { kind: "unavailable" };
  }
  if (status === 429) return { kind: "throttled" };
  if (status >= 500) return { kind: "server" };
  return { kind: "other" };
}

/** Whole minutes to wait, rounded up, so it is never too soon. */
export const retryAfterMinutes = (seconds: number) =>
  Math.max(1, Math.ceil(seconds / 60));

export function describeFailure(
  t: Translate,
  failure: TwoFactorFailure,
  { recovery = false }: { recovery?: boolean } = {},
): string {
  switch (failure.kind) {
    case "wrong-code":
      return recovery || failure.recovery
        ? t("authTwoFactorRecoveryCodeIncorrect")
        : t("authTwoFactorCodeIncorrect");
    case "expired":
      return t("authTwoFactorExpired");
    case "locked":
      return t("authTwoFactorLocked", {
        minutes: retryAfterMinutes(failure.retryAfterSeconds),
      });
    case "throttled":
      return t("authTooManyTries");
    case "wrong-password":
      return t("settingsPasswordWrongCurrent");
    case "required-by-admin":
      return t("settingsTwoFactorRequiredByAdmin");
    case "current-code-required":
      return t("settingsTwoFactorCurrentCodeRequired");
    case "setup-not-started":
      return t("settingsTwoFactorSetupNotStarted");
    case "unavailable":
      return t("settingsTwoFactorUnavailable");
    case "network":
      return t("errorUnreachable");
    case "server":
      return t("errorServer");
    case "other":
      return t("authTwoFactorFailed");
  }
}

/* ------------------------------ recovery codes ----------------------------- */

const RECOVERY_ALPHABET = "abcdefghjkmnpqrstuvwxyz23456789";
const RECOVERY_LENGTH = 10;

/** Lower case, without spaces or dashes: how the server compares them. */
export function normalizeRecoveryCode(input: string): string {
  return input.toLowerCase().replace(/[\s\-‐-―−]/g, "");
}

export function isRecoveryCode(input: string): boolean {
  const code = normalizeRecoveryCode(input);
  return (
    code.length === RECOVERY_LENGTH &&
    [...code].every((char) => RECOVERY_ALPHABET.includes(char))
  );
}

/** “k7m29xqpab” → “k7m29-xqpab”. Leaves a partial entry readable. */
export function formatRecoveryCode(input: string): string {
  const code = normalizeRecoveryCode(input).slice(0, RECOVERY_LENGTH);
  return code.length > 5 ? `${code.slice(0, 5)}-${code.slice(5)}` : code;
}

export function recoveryCodesFile(
  t: Translate,
  codes: readonly string[],
): string {
  return [
    t("authRecoveryCodesFileTitle", { app: t("appName") }),
    "",
    t("authRecoveryCodesFileHint"),
    "",
    ...codes,
    "",
  ].join("\n");
}

/* ------------------------------- setup helpers ------------------------------ */

/** “JBSWY3DPEHPK3PXP” → “JBSW Y3DP EHPK 3PXP”. */
export function groupSecret(secret: string): string {
  return secret.replace(/\s+/g, "").replace(/(.{4})(?=.)/g, "$1 ");
}

/** “Last used today”, “Last used 3 days ago”, “Never used”. */
export function lastUsedLabel(
  t: Translate,
  locale: string,
  iso: string | null | undefined,
  now: Date = new Date(),
): string {
  if (!iso) return t("settingsTwoFactorNeverUsed");
  const date = new Date(iso);
  const startOfDay = (d: Date) =>
    new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
  const days = Math.round((startOfDay(now) - startOfDay(date)) / 86_400_000);
  if (days < 30)
    return t("settingsTwoFactorLastUsedDaysAgo", { days: Math.max(0, days) });
  return t("settingsTwoFactorLastUsedOn", {
    date: new Intl.DateTimeFormat(locale, {
      month: "short",
      day: "numeric",
      year: "numeric",
    }).format(date),
  });
}
