import { OAUTH_REDIRECT_URI_MAX_LENGTH } from './oauth.constants';

// A browser would run or open these itself instead of handing over to an app.
const REFUSED_SCHEMES = new Set([
  'about:',
  'blob:',
  'data:',
  'file:',
  'javascript:',
  'vbscript:',
  'view-source:',
]);

const LOOPBACK_HOSTS = new Set(['localhost', '127.0.0.1', '[::1]']);

function parse(uri: string): URL | null {
  try {
    return new URL(uri);
  } catch {
    return null;
  }
}

/**
 * Web addresses and app links like `cursor://…` are both allowed: desktop
 * apps are sent back through their own link scheme (RFC 8252).
 */
export function isAllowedRedirectUri(uri: string): boolean {
  if (!uri || uri.length > OAUTH_REDIRECT_URI_MAX_LENGTH) return false;
  if (uri.includes('#') || /\s/.test(uri)) return false;
  const url = parse(uri);
  return !!url && !REFUSED_SCHEMES.has(url.protocol);
}

const isLoopback = (url: URL): boolean =>
  url.protocol === 'http:' && LOOPBACK_HOSTS.has(url.hostname);

/**
 * Exact match, except that an app listening on this computer may use any
 * port (RFC 8252, section 7.3).
 */
export function redirectUriMatches(
  registered: string[],
  requested: string,
): boolean {
  if (registered.includes(requested)) return true;
  const url = parse(requested);
  if (!url || !isLoopback(url)) return false;
  return registered.some((candidate) => {
    const other = parse(candidate);
    return (
      !!other &&
      isLoopback(other) &&
      other.hostname === url.hostname &&
      other.pathname === url.pathname &&
      other.search === url.search
    );
  });
}

/**
 * Where a redirect leads, for a person to check: the host of a web address,
 * or the whole of an app link, which can hide a web address behind its scheme.
 */
export function redirectDestination(uri: string): string {
  const url = parse(uri);
  if (url?.protocol === 'http:' || url?.protocol === 'https:') return url.host;
  return uri.split(/[?#]/)[0];
}

/** The redirect address with the answer's parameters added. */
export function redirectWith(
  uri: string,
  params: Record<string, string | undefined>,
): string {
  const url = new URL(uri);
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined) url.searchParams.set(key, value);
  }
  return url.toString();
}
