import { describe, expect, it } from 'vitest';
import {
  isAllowedRedirectUri,
  redirectDestination,
  redirectUriMatches,
  redirectWith,
} from './redirect-uri.util';

describe('isAllowedRedirectUri', () => {
  it.each([
    'https://claude.ai/api/mcp/auth_callback',
    'http://localhost:33418/callback',
    'http://127.0.0.1/callback',
    'cursor://anysphere.cursor-mcp/oauth/callback',
    'vscode://vscode.github-authentication/did-authenticate',
    'com.example.app:/oauth',
  ])('allows %s', (uri) => {
    expect(isAllowedRedirectUri(uri)).toBe(true);
  });

  it.each([
    '',
    'not an address',
    '/relative/path',
    'https://example.com/cb#fragment',
    'https://example.com/a b',
    'javascript:alert(1)',
    'JavaScript:alert(1)',
    'data:text/html,hello',
    'file:///etc/passwd',
    'vbscript:msgbox',
    'about:blank',
    'blob:https://example.com/1',
    `https://example.com/${'a'.repeat(2000)}`,
  ])('refuses %s', (uri) => {
    expect(isAllowedRedirectUri(uri)).toBe(false);
  });
});

describe('redirectUriMatches', () => {
  it('needs an exact match for a web address', () => {
    const registered = ['https://app.example.com/callback'];
    expect(redirectUriMatches(registered, registered[0])).toBe(true);
    expect(
      redirectUriMatches(registered, 'https://app.example.com/callback/'),
    ).toBe(false);
    expect(
      redirectUriMatches(registered, 'https://app.example.com/callback?x=1'),
    ).toBe(false);
    expect(
      redirectUriMatches(registered, 'https://app.example.com:8443/callback'),
    ).toBe(false);
    expect(
      redirectUriMatches(registered, 'https://evil.example.com/callback'),
    ).toBe(false);
  });

  it('lets an app on this computer use any port', () => {
    const registered = ['http://127.0.0.1/callback'];
    expect(
      redirectUriMatches(registered, 'http://127.0.0.1:52100/callback'),
    ).toBe(true);
    expect(
      redirectUriMatches(['http://localhost:3000/cb'], 'http://localhost:9/cb'),
    ).toBe(true);
  });

  it('holds a loopback address to its host and path', () => {
    const registered = ['http://127.0.0.1/callback'];
    expect(redirectUriMatches(registered, 'http://127.0.0.1:5/other')).toBe(
      false,
    );
    expect(redirectUriMatches(registered, 'http://localhost:5/callback')).toBe(
      false,
    );
    expect(redirectUriMatches(registered, 'https://127.0.0.1:5/callback')).toBe(
      false,
    );
    expect(
      redirectUriMatches(registered, 'http://127.0.0.1.evil.test/callback'),
    ).toBe(false);
  });

  it('does not treat a web address as loopback', () => {
    expect(
      redirectUriMatches(
        ['https://app.example.com/cb'],
        'http://localhost:1/cb',
      ),
    ).toBe(false);
  });
});

describe('redirectDestination', () => {
  it('names the host of a web address', () => {
    expect(redirectDestination('https://claude.ai/api/callback?x=1')).toBe(
      'claude.ai',
    );
    expect(redirectDestination('http://localhost:33418/cb')).toBe(
      'localhost:33418',
    );
  });

  it('shows an app link whole, without its parameters', () => {
    expect(redirectDestination('cursor://anysphere/cb?x=1#top')).toBe(
      'cursor://anysphere/cb',
    );
    expect(redirectDestination('x-safari-https://other.example/cb')).toBe(
      'x-safari-https://other.example/cb',
    );
    expect(redirectDestination('microsoft-edge:https://other.example/')).toBe(
      'microsoft-edge:https://other.example/',
    );
  });

  it('names the real host when a web address carries a sign-in part', () => {
    expect(redirectDestination('https://claude.ai@other.example/cb')).toBe(
      'other.example',
    );
  });
});

describe('redirectWith', () => {
  it('adds the answer and keeps what was there', () => {
    expect(
      redirectWith('https://app.example.com/cb?keep=1', {
        code: 'a b',
        state: undefined,
        iss: 'https://notes.example.com',
      }),
    ).toBe(
      'https://app.example.com/cb?keep=1&code=a+b&iss=https%3A%2F%2Fnotes.example.com',
    );
  });

  it('works for an app link', () => {
    expect(redirectWith('cursor://host/cb', { code: 'x' })).toBe(
      'cursor://host/cb?code=x',
    );
  });
});
