import type { ReadResourceResult } from '@modelcontextprotocol/sdk/types.js';
import type { McpServices } from '../tools/tools';
import type { McpUserContext } from '../mcp-auth.context';

/**
 * MCP Apps `ui://` resource (plan P7/P10 / MCP Apps extension).
 *
 * The viewer page is rendered by the web app (Next.js) at
 * `${baseUrl}/mcp-app/note-viewer` from the shared React components — one
 * source of truth for presentation (JSX + type safety). This resource
 * SSR-fetches that page, rewrites its asset URLs to the public base, and serves
 * it with the MCP Apps mime type (`text/html;profile=mcp-app`) so the host
 * mounts it as an app iframe.
 */

export const UI_VIEWER_URI = 'ui://anchor/note-viewer';
const VIEWER_PATH = '/mcp-app/note-viewer';
const CACHE_TTL_MS = 60_000;
const MCP_APP_MIME = 'text/html;profile=mcp-app';

let cached: {
  internalBaseUrl: string;
  publicBaseUrl: string;
  html: string;
  at: number;
} | null = null;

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

/**
 * Rewrite `/`-prefixed `/_next/...` asset paths (both attribute values and the
 * strings inside inline flight payloads) to the public base, and inject a
 * `<base>` so relative dynamic-chunk loads also resolve against it.
 */
function rebaseAssets(html: string, publicBase: string): string {
  const withBase = /<head[^>]*>/i.test(html)
    ? html.replace(/<head([^>]*)>/i, `<head$1><base href="${publicBase}/">`)
    : html;
  return withBase.replace(/\/_next\//g, `${publicBase}/_next/`);
}

/**
 * Fetch (and cache) the SSR viewer HTML from the web app. The cache is keyed
 * on both the internal fetch URL and the public base URL, since the returned
 * HTML has the public base baked into its rewritten asset URLs.
 */
export async function fetchViewerHtml(
  internalBaseUrl: string,
  publicBaseUrl: string,
): Promise<string> {
  const internalBase = (internalBaseUrl || '').replace(/\/+$/, '');
  const publicBase = (publicBaseUrl || internalBase).replace(/\/+$/, '');
  const now = Date.now();
  if (
    cached &&
    cached.internalBaseUrl === internalBase &&
    cached.publicBaseUrl === publicBase &&
    now - cached.at < CACHE_TTL_MS
  ) {
    return cached.html;
  }
  const res = await fetch(`${internalBase}${VIEWER_PATH}`, {
    headers: { accept: 'text/html' },
  });
  if (!res.ok) {
    throw new Error(`viewer route returned ${res.status}`);
  }
  const html = rebaseAssets(await res.text(), publicBase);
  cached = {
    internalBaseUrl: internalBase,
    publicBaseUrl: publicBase,
    html,
    at: now,
  };
  return html;
}

export const noteViewerResource: McpResource_ = {
  name: 'anchor-note-viewer',
  uri: UI_VIEWER_URI,
  description:
    'Interactive note viewer UI (MCP App). Rendered by the Anchor web app; fetches note content via note_render.',
  mimeType: MCP_APP_MIME,
  async load(_user, _uri, services): Promise<ReadResourceResult> {
    const publicBase = (services.baseUrl || '').replace(/\/+$/, '');
    const html = await fetchViewerHtml(
      services.internalBaseUrl,
      services.baseUrl,
    );
    return {
      contents: [
        {
          uri: UI_VIEWER_URI,
          mimeType: MCP_APP_MIME,
          text: html,
          // Hosts enforce CSP from the contents item's _meta.ui.csp.
          _meta: { ui: { csp: { resourceDomains: [originOf(publicBase)] } } },
        },
      ],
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
