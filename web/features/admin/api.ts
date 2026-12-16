import { api } from "@/lib/api/client";
import type {
  AdminStats,
  AdminUser,
  AiAppsSettings,
  CreateUserDto,
  OidcSettings,
  RegistrationSettings,
  ResetPasswordResponse,
  TwoFactorPolicy,
  TwoFactorSettings,
  UpdateAiAppsSettingsDto,
  UpdateOidcSettingsDto,
  UpdateRegistrationModeDto,
  UpdateUserDto,
  UsersListResponse,
} from "./types";

/** The version the server reports, such as "0.18.1". */
export async function getServerVersion(): Promise<string> {
  const health = await api.get("api/health").json<{ version: string }>();
  return health.version;
}

export async function getAdminStats(): Promise<AdminStats> {
  return api.get("api/admin/stats").json<AdminStats>();
}

export async function getUsers(
  skip = 0,
  take = 50,
  filter: { q?: string; status?: "active" | "pending" } = {},
): Promise<UsersListResponse> {
  return api
    .get("api/admin/users", {
      searchParams: {
        skip: skip.toString(),
        take: take.toString(),
        ...(filter.q ? { q: filter.q } : {}),
        ...(filter.status ? { status: filter.status } : {}),
      },
    })
    .json<UsersListResponse>();
}

export async function createUser(data: CreateUserDto): Promise<AdminUser> {
  return api.post("api/admin/users", { json: data }).json<AdminUser>();
}

export async function updateUser(
  id: string,
  data: UpdateUserDto,
): Promise<AdminUser> {
  return api.patch(`api/admin/users/${id}`, { json: data }).json<AdminUser>();
}

export async function deleteUser(id: string): Promise<{ message: string }> {
  return api.delete(`api/admin/users/${id}`).json<{ message: string }>();
}

export async function resetPassword(
  id: string,
  newPassword?: string,
): Promise<ResetPasswordResponse> {
  return api
    .post(`api/admin/users/${id}/reset-password`, {
      json: { newPassword },
    })
    .json<ResetPasswordResponse>();
}

export async function getRegistrationSettings(): Promise<RegistrationSettings> {
  return api
    .get("api/admin/settings/registration")
    .json<RegistrationSettings>();
}

export async function updateRegistrationMode(
  data: UpdateRegistrationModeDto,
): Promise<RegistrationSettings> {
  return api
    .patch("api/admin/settings/registration", { json: data })
    .json<RegistrationSettings>();
}

export async function getPendingUsers(): Promise<AdminUser[]> {
  return api.get("api/admin/users/pending").json<AdminUser[]>();
}

export async function approveUser(id: string): Promise<AdminUser> {
  return api.post(`api/admin/users/${id}/approve`).json<AdminUser>();
}

export async function rejectUser(id: string): Promise<{ message: string }> {
  return api.post(`api/admin/users/${id}/reject`).json<{ message: string }>();
}

export async function getOidcSettings(): Promise<OidcSettings> {
  return api.get("api/admin/settings/oidc").json<OidcSettings>();
}

export async function updateOidcSettings(
  data: UpdateOidcSettingsDto,
): Promise<OidcSettings> {
  return api
    .patch("api/admin/settings/oidc", { json: data })
    .json<OidcSettings>();
}

export async function getAiAppsSettings(): Promise<AiAppsSettings> {
  return api.get("api/admin/settings/mcp").json<AiAppsSettings>();
}

export async function updateAiAppsSettings(
  data: UpdateAiAppsSettingsDto,
): Promise<AiAppsSettings> {
  return api
    .patch("api/admin/settings/mcp", { json: data })
    .json<AiAppsSettings>();
}

export async function getTwoFactorSettings(): Promise<TwoFactorSettings> {
  return api.get("api/admin/settings/two-factor").json<TwoFactorSettings>();
}

export async function updateTwoFactorPolicy(
  policy: TwoFactorPolicy,
): Promise<TwoFactorSettings> {
  return api
    .patch("api/admin/settings/two-factor", { json: { policy } })
    .json<TwoFactorSettings>();
}

export async function resetTwoFactor(id: string): Promise<{ message: string }> {
  return api
    .post(`api/admin/users/${id}/reset-2fa`)
    .json<{ message: string }>();
}
