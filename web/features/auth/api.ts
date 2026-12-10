import { api } from "@/lib/api/client";
import { setAccessToken, setRefreshToken } from "./store";
import type {
  ApiTokenResponse,
  AuthResponse,
  ChangePasswordCredentials,
  LoginCredentials,
  LogoutResponse,
  OidcConfig,
  RegisterCredentials,
  RegisterOutcome,
  RegistrationMode,
  Session,
  SignInOutcome,
  Tokens,
  TotpEnabled,
  TotpSetup,
  TwoFactorLoginDto,
  TwoFactorStatus,
  UpdateProfileDto,
  User,
} from "./types";
import { registerOutcome, signInOutcomeOf } from "./utils/two-factor";

export async function login(
  credentials: LoginCredentials,
): Promise<SignInOutcome> {
  return signInOutcomeOf(() =>
    api.post("api/auth/login", { json: credentials }).json<AuthResponse>(),
  );
}

export async function register(
  credentials: RegisterCredentials,
): Promise<RegisterOutcome> {
  const body = await api
    .post("api/auth/register", { json: credentials })
    .json<Parameters<typeof registerOutcome>[0]>();
  return registerOutcome(body);
}

export async function loginWithTwoFactor(
  dto: TwoFactorLoginDto,
): Promise<Session> {
  return api.post("api/auth/login/2fa", { json: dto }).json<Session>();
}

/* The setup an admin requires, before the first session: the challenge
   stands in for the bearer token. */

export async function enrollTotpSetup(challenge: string): Promise<TotpSetup> {
  return api
    .post("api/auth/enroll/totp/setup", { json: { challenge } })
    .json<TotpSetup>();
}

export async function enrollTotpEnable(dto: {
  challenge: string;
  code: string;
}): Promise<TotpEnabled & { user: User }> {
  return api
    .post("api/auth/enroll/totp/enable", { json: dto })
    .json<TotpEnabled & { user: User }>();
}

/* Settings › Two-factor authentication */

export async function getTwoFactorStatus(): Promise<TwoFactorStatus> {
  return api.get("api/auth/2fa").json<TwoFactorStatus>();
}

/** Always the password; a code too, to replace an authenticator that is on. */
export async function setupTotp(current: {
  password: string;
  code?: string;
  recoveryCode?: string;
}): Promise<TotpSetup> {
  return api.post("api/auth/2fa/setup", { json: current }).json<TotpSetup>();
}

export async function enableTotp(
  code: string,
): Promise<Tokens & { recoveryCodes: string[] }> {
  return api.post("api/auth/2fa/enable", { json: { code } }).json();
}

export async function disableTotp(dto: {
  password: string;
  code?: string;
  recoveryCode?: string;
}): Promise<{ message: string }> {
  return api.post("api/auth/2fa/disable", { json: dto }).json();
}

export async function regenerateRecoveryCodes(dto: {
  password: string;
  code: string;
}): Promise<{ recoveryCodes: string[] }> {
  return api.post("api/auth/2fa/recovery-codes", { json: dto }).json();
}

export async function getMe(): Promise<User> {
  return api.get("api/auth/me").json<User>();
}

export async function getRegistrationMode(): Promise<{
  mode: RegistrationMode;
}> {
  return api
    .get("api/auth/registration-mode")
    .json<{ mode: RegistrationMode }>();
}

/** Signs out every other device; this one carries on with new tokens. */
export async function changePassword(
  credentials: ChangePasswordCredentials,
): Promise<void> {
  const tokens = await api
    .post("api/auth/change-password", { json: credentials })
    .json<Partial<Tokens>>();
  if (tokens.access_token && tokens.refresh_token) {
    setAccessToken(tokens.access_token);
    setRefreshToken(tokens.refresh_token);
  }
}

export async function deleteAccount(password?: string): Promise<void> {
  await api.post("api/auth/delete-account", { json: { password } });
}

export async function updateProfile(data: UpdateProfileDto): Promise<User> {
  return api.patch("api/auth/profile", { json: data }).json<User>();
}

export async function uploadProfileImage(imageFile: File): Promise<User> {
  const formData = new FormData();
  formData.append("image", imageFile);
  return api.post("api/auth/profile/image", { body: formData }).json<User>();
}

export async function removeProfileImage(): Promise<User> {
  return api.delete("api/auth/profile/image").json<User>();
}

export async function getApiToken(): Promise<ApiTokenResponse> {
  return api.get("api/auth/api-token").json<ApiTokenResponse>();
}

export async function regenerateApiToken(): Promise<ApiTokenResponse> {
  return api.post("api/auth/api-token/regenerate").json<ApiTokenResponse>();
}

export async function revokeApiToken(): Promise<ApiTokenResponse> {
  return api.delete("api/auth/api-token").json<ApiTokenResponse>();
}

export async function setApiTokenScope(
  scope: "readOnly" | "readWrite",
): Promise<{ scope: "readOnly" | "readWrite" }> {
  return api
    .patch("api/auth/api-token/scope", { json: { scope } })
    .json<{ scope: "readOnly" | "readWrite" }>();
}

export async function getOidcConfig(): Promise<OidcConfig> {
  return api.get("api/auth/oidc/config").json<OidcConfig>();
}

export async function exchangeOidcCode(code: string): Promise<SignInOutcome> {
  return signInOutcomeOf(() =>
    api.post("api/auth/oidc/exchange", { json: { code } }).json<AuthResponse>(),
  );
}

export async function revokeRefreshToken(
  refreshToken?: string | null,
): Promise<LogoutResponse> {
  if (!refreshToken) return {};
  return api
    .post("api/auth/logout", { json: { refreshToken } })
    .json<LogoutResponse>();
}
