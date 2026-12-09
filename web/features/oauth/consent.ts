/**
 * The OAuth consent page's needs: the server hands the browser here with a
 * one-time consent id and the page asks the server what is being approved.
 * The browser's session cookie is the credential — no app tokens involved,
 * so the page works in a tab the MCP client just opened.
 */

export type ConsentRequest =
  | { kind: "ready"; consentId: string }
  /** Too late: the consent was answered already, or it expired. */
  | { kind: "expired" }
  /** No consent id came with the address. */
  | { kind: "missing" };

export type ConsentDetails = {
  clientName: string;
  /** True when the app asked for write access, not just reading. */
  canEdit: boolean;
};

/** Read the consent page's inputs, the way the server's redirects leave them. */
export function consentRequestOf(params: {
  consentId: string | null;
  error: string | null;
}): ConsentRequest {
  if (params.error === "expired") return { kind: "expired" };
  if (!params.consentId) return { kind: "missing" };
  return { kind: "ready", consentId: params.consentId };
}

/** Ask the server what the request is about; null when nothing usable is pending. */
export async function fetchConsent(
  consentId: string,
): Promise<ConsentDetails | null> {
  let response: Response;
  try {
    response = await fetch(
      `/api/oauth/consent/${encodeURIComponent(consentId)}`,
      { credentials: "same-origin", headers: { Accept: "application/json" } },
    );
  } catch {
    // Nothing sensible is pending if we cannot reach the server.
    return null;
  }
  if (!response.ok) return null;

  const body = (await response.json()) as {
    clientName?: unknown;
    scopes?: unknown;
  };
  if (typeof body.clientName !== "string" || body.clientName.trim() === "")
    return null;
  if (!Array.isArray(body.scopes)) return null;

  return {
    clientName: body.clientName,
    canEdit: body.scopes.includes("read-write"),
  };
}
