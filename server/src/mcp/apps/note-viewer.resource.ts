import type { ReadResourceResult } from '@modelcontextprotocol/sdk/types.js';
import type { McpServices } from '../tools/tools';
import type { McpUserContext } from '../mcp-auth.context';

/**
 * MCP Apps `ui://` resource (plan P7/P10 / MCP Apps extension).
 *
 * Instead of hand-written inline HTML, the viewer page is rendered by the web
 * app (Next.js) at `${baseUrl}/mcp-app/note-viewer` from the shared React
 * components — one source of truth for presentation (JSX + type safety). This
 * resource SSR-fetches that page and serves it to the host, caching briefly so
 * a burst of reads doesn't hammer the web app.
 */

export const UI_VIEWER_URI = 'ui://anchor/note-viewer';
const VIEWER_PATH = '/mcp-app/note-viewer';
const CACHE_TTL_MS = 60_000;

let cached: { baseUrl: string; html: string; at: number } | null = null;

/** Clear the viewer HTML cache (tests / manual refresh). */
export function clearViewerCache(): void {
  cached = null;
}

const originOf = (url: string): string => {
  try {
    return new URL(url).origin;
  } catch {
    return url;
  }
};

/** Rewrite relative /_next/ asset URLs to the public origin so they resolve. */
const rewriteAssetUrls = (html: string, publicBase: string): string =>
  html.replace(/((?:src|href)=")\/_next\//g, `$1${publicBase}/_next/`);

/**
 * The MCP Apps CSP declaration: which origins the embedded viewer may load its
 * Next.js bundles from. The host uses this to configure the iframe's sandbox.
 */
export function viewerCspMeta(publicBaseUrl: string): {
  _meta: { ui: { csp: { resourceDomains: string[] } } };
} {
  return {
    _meta: {
      ui: { csp: { resourceDomains: [originOf(publicBaseUrl)] } },
    },
  };
}

/**
 * Fetch (and cache) the SSR viewer HTML from the web app, rewriting its
 * relative asset URLs to the public base so they load inside the host's iframe.
 */
export async function fetchViewerHtml(
  internalBaseUrl: string,
  publicBaseUrl: string,
): Promise<string> {
  const base = (internalBaseUrl || '').replace(/\/+$/, '');
  const now = Date.now();
  if (cached && cached.baseUrl === base && now - cached.at < CACHE_TTL_MS) {
    return cached.html;
  }
  const res = await fetch(`${base}${VIEWER_PATH}`, {
    headers: { accept: 'text/html' },
  });
  if (!res.ok) {
    throw new Error(`viewer route returned ${res.status}`);
  }
  const raw = await res.text();
  const html = rewriteAssetUrls(
    raw,
    (publicBaseUrl || base).replace(/\/+$/, ''),
  );
  cached = { baseUrl: base, html, at: now };
  return html;
}

export const noteViewerResource: McpResource_ = {
  name: 'anchor-note-viewer',
  uri: UI_VIEWER_URI,
  description:
    'Interactive note viewer UI (MCP App). Rendered by the Anchor web app; fetches note content via note_render.',
  mimeType: 'text/html',
  async load(_user, _uri, services): Promise<ReadResourceResult> {
    const html = await fetchViewerHtml(
      services.internalBaseUrl,
      services.baseUrl,
    );
    return {
      contents: [{ uri: UI_VIEWER_URI, mimeType: 'text/html', text: html }],
    };
  },
};

// Local structural type to avoid a circular import with the shared McpResource.
type McpResource_ = {
  name: string;
  uri: string;
  description: string;
  mimeType?: string;
  load: (
    user: McpUserContext,
    uri: string,
    services: McpServices,
  ) => Promise<ReadResourceResult>;
};

export const mcpAppsResources: Record<string, McpResource_> = {
  [noteViewerResource.name]: noteViewerResource,
};
