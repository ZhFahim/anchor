import type { AuthorizationRequest } from "./types";

const OPTIONAL_PARAMS = [
  "response_type",
  "code_challenge",
  "code_challenge_method",
  "scope",
  "state",
] as const;

/** The request in the page's address, or null when it names no app. */
export function readAuthorizationRequest(
  params: URLSearchParams,
): AuthorizationRequest | null {
  const clientId = params.get("client_id");
  const redirectUri = params.get("redirect_uri");
  if (!clientId || !redirectUri) return null;
  const request: AuthorizationRequest = {
    client_id: clientId,
    redirect_uri: redirectUri,
  };
  for (const name of OPTIONAL_PARAMS) {
    const value = params.get(name);
    if (value) request[name] = value;
  }
  return request;
}

// A browser would run or open these itself instead of handing over to an app.
const REFUSED_SCHEMES = new Set([
  "about:",
  "blob:",
  "data:",
  "file:",
  "javascript:",
  "vbscript:",
  "view-source:",
]);

/** Whether the browser may be sent to the address the server answered with. */
export function isSafeReturnAddress(address: string): boolean {
  try {
    return !REFUSED_SCHEMES.has(new URL(address).protocol);
  } catch {
    return false;
  }
}

/** True for a web address; false for an app link like "cursor://…". */
export function isWebAddress(address: string): boolean {
  return /^https?:/i.test(address);
}
