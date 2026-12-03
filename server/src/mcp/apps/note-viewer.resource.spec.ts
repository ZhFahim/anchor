import { afterEach, beforeEach, describe, it, expect, vi } from 'vitest';

import {
  noteViewerResource,
  mcpAppsResources,
  fetchViewerHtml,
  clearViewerCache,
  UI_VIEWER_URI,
} from './note-viewer.resource';
import type { McpUserContext } from '../mcp-auth.context';

const user: McpUserContext = {
  userId: 'u1',
  authMethod: 'apiToken',
  scope: 'readOnly',
};

describe('MCP Apps note-viewer resource', () => {
  beforeEach(() => clearViewerCache());
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it('is registered under the ui:// scheme and MCP Apps mime type', () => {
    expect(Object.keys(mcpAppsResources)).toContain('anchor-note-viewer');
    expect(noteViewerResource.uri).toBe(UI_VIEWER_URI);
    expect(noteViewerResource.uri.startsWith('ui://')).toBe(true);
    expect(noteViewerResource.mimeType).toBe('text/html;profile=mcp-app');
  });

  it('serves the SSR viewer HTML with the app mime type and CSP meta', async () => {
    const html = '<!doctype html><html><body>SSR viewer</body></html>';
    const fetchSpy = vi
      .spyOn(globalThis, 'fetch')
      .mockResolvedValue(new Response(html, { status: 200 }));

    const result = await noteViewerResource.load(user, UI_VIEWER_URI, {
      internalBaseUrl: 'https://notes.example.com',
      baseUrl: 'https://notes.example.com',
    } as never);
    const content = result.contents[0] as unknown as {
      text: string;
      mimeType: string;
      _meta: { ui: { csp: { resourceDomains: string[] } } };
    };
    expect(content.text).toContain('SSR viewer');
    expect(content.mimeType).toBe('text/html;profile=mcp-app');
    expect(content._meta.ui.csp.resourceDomains).toEqual([
      'https://notes.example.com',
    ]);
    expect(fetchSpy).toHaveBeenCalledWith(
      'https://notes.example.com/mcp-app/note-viewer',
      expect.anything(),
    );
  });

  it('rewrites /_next/ asset paths and injects a base href', async () => {
    const html =
      '<!doctype html><html><head></head><body>' +
      '<script src="/_next/static/chunks/main.js"></script>' +
      '<script>self.__next_f.push([1,"/_next/static/chunks/x.js"])</script>' +
      '</body></html>';
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(html, { status: 200 }),
    );

    const out = await fetchViewerHtml(
      'http://127.0.0.1:3000',
      'https://notes.example.com',
    );
    expect(out).toContain('<base href="https://notes.example.com/">');
    expect(out).toContain(
      'src="https://notes.example.com/_next/static/chunks/main.js"',
    );
    expect(out).toContain(
      'self.__next_f.push([1,"https://notes.example.com/_next/static/chunks/x.js"])',
    );
  });

  it('throws when the viewer route is unavailable', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response('nope', { status: 500 }),
    );
    await expect(
      fetchViewerHtml('https://notes.example.com', 'https://notes.example.com'),
    ).rejects.toThrow();
  });
});
