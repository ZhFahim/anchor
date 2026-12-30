import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  Logger,
  UnauthorizedException,
} from '@nestjs/common';
import { OidcService } from './oidc.service';
import { SessionService } from '../sessions/session.service';
import { OidcConfigService } from './oidc-config.service';
import { OidcClientService } from './oidc-client.service';
import { OidcStateService } from './oidc-state.service';
import { OidcUserService } from './oidc-user.service';
import { TwoFactorService } from '../two-factor/two-factor.service';
import { SyncEventsService } from '../../sync/sync-events.service';
import { UserStatus } from '../../generated/prisma/enums';

describe('OidcService redirects', () => {
  const APP_URL = 'https://notes.example.com';

  const oidcConfigService = {
    getAppUrl: vi.fn(() => APP_URL),
    getConfig: vi.fn(() =>
      Promise.resolve({ enabled: true, syncSignOut: true }),
    ),
  };
  const oidcClientService = {
    generateState: vi.fn(() => 'state-1'),
    generatePKCE: vi.fn(() =>
      Promise.resolve({ codeVerifier: 'verifier', codeChallenge: 'challenge' }),
    ),
    buildAuthorizationUrl: vi.fn(() =>
      Promise.resolve('https://idp.example.com/authorize'),
    ),
    exchangeCodeForTokens: vi.fn<() => Promise<unknown>>(() =>
      Promise.resolve({
        access_token: 'idp-token',
        claims: () => ({ sub: 'sub-1', email: 'pat@example.com' }),
      }),
    ),
    exchangeMobileCode: vi.fn<() => Promise<unknown>>(() =>
      Promise.resolve({
        access_token: 'idp-token',
        id_token: 'id-token',
        claims: () => ({
          sub: 'sub-1',
          sid: 'idp-session',
          email: 'pat@example.com',
        }),
      }),
    ),
    fetchUserInfo: vi.fn(() =>
      Promise.resolve({ sub: 'sub-1', email: 'pat@example.com', name: 'Pat' }),
    ),
    signOutUrl: vi.fn<(idToken: string) => Promise<string | undefined>>(),
    verifyLogoutToken:
      vi.fn<(token: string) => Promise<{ sub?: string; sid?: string }>>(),
  };
  const oidcStateService = {
    storeState: vi.fn<OidcStateService['storeState']>(),
    getState: vi.fn(),
    deleteState: vi.fn(),
    storeExchangeResult: vi.fn(),
    consumeExchangeCode: vi.fn(),
  };
  const oidcUserService = {
    findIdBySubject: vi.fn<(subject: string) => Promise<string | undefined>>(),
    findOrCreateUser: vi.fn<() => Promise<unknown>>(() =>
      Promise.resolve({
        id: 'user-1',
        email: 'pat@example.com',
        name: 'Pat',
        profileImage: null,
        isAdmin: false,
        status: UserStatus.active,
        createdAt: new Date(),
        updatedAt: new Date(),
      }),
    ),
  };
  const sessions = {
    signIn: vi.fn(() =>
      Promise.resolve({
        access_token: 'access',
        refresh_token: 'refresh',
        user: { id: 'user-1' },
      }),
    ),
    endProviderSessions: vi.fn<SessionService['endProviderSessions']>(),
  };
  const twoFactor = {
    gateSignIn: vi.fn<TwoFactorService['gateSignIn']>(),
  };
  const syncEvents = { disconnect: vi.fn() };

  let service: OidcService;

  beforeEach(() => {
    vi.clearAllMocks();
    vi.spyOn(Logger.prototype, 'warn').mockImplementation(() => {});
    vi.spyOn(Logger.prototype, 'error').mockImplementation(() => {});
    vi.spyOn(Logger.prototype, 'log').mockImplementation(() => {});
    service = new OidcService(
      sessions as unknown as SessionService,
      oidcConfigService as unknown as OidcConfigService,
      oidcClientService as unknown as OidcClientService,
      oidcStateService as unknown as OidcStateService,
      oidcUserService as unknown as OidcUserService,
      twoFactor as unknown as TwoFactorService,
      syncEvents as unknown as SyncEventsService,
    );
  });

  const storedRedirect = () => oidcStateService.storeState.mock.lastCall?.[2];

  const finishSignIn = (redirectUrl: string) => {
    oidcStateService.getState.mockReturnValue({
      state: 'state-1',
      codeVerifier: 'verifier',
      redirectUrl,
      expiresAt: Date.now() + 60_000,
    });
    return service.handleCallback(
      `${APP_URL}/api/auth/oidc/callback?code=c&state=state-1`,
      'state-1',
    );
  };

  describe('when signing in starts', () => {
    it.each([
      ['/\\evil.com'],
      ['//evil.com'],
      ['https://evil.com'],
      ['https://evil.com/notes'],
      ['javascript:alert(1)'],
    ])('turns down %s', async (redirect) => {
      await expect(service.getAuthorizationUrl(redirect)).rejects.toThrow(
        BadRequestException,
      );
      expect(oidcStateService.storeState).not.toHaveBeenCalled();
    });

    it('keeps a path with its search and hash', async () => {
      await service.getAuthorizationUrl('/notes/abc?x=1#y');
      expect(storedRedirect()).toBe('/notes/abc?x=1#y');
    });

    it('keeps an encoded backslash as part of the path on this site', async () => {
      await service.getAuthorizationUrl('/%5Cevil.com');
      expect(storedRedirect()).toBe('/%5Cevil.com');
    });

    it('turns an address on this site into its path', async () => {
      await service.getAuthorizationUrl(`${APP_URL}/notes/abc?x=1#y`);
      expect(storedRedirect()).toBe('/notes/abc?x=1#y');
    });

    it('stores nothing when there is no redirect', async () => {
      await service.getAuthorizationUrl(undefined);
      expect(storedRedirect()).toBeUndefined();
    });
  });

  describe('when the provider sends the user back', () => {
    it.each([
      ['/\\evil.com'],
      ['//evil.com'],
      ['https://evil.com'],
      ['javascript:alert(1)'],
    ])('sends %s to the home page instead', async (redirect) => {
      expect((await finishSignIn(redirect)).redirectUrl).toBe('/');
    });

    it('returns to the stored path', async () => {
      expect((await finishSignIn('/notes/abc?x=1#y')).redirectUrl).toBe(
        '/notes/abc?x=1#y',
      );
    });
  });

  describe('handing out the session', () => {
    const codeRequired = () =>
      new UnauthorizedException({ code: 'TWO_FACTOR_REQUIRED' });

    it('hands out nothing at the callback', async () => {
      oidcStateService.getState.mockReturnValue({
        state: 'state-1',
        codeVerifier: 'verifier',
        expiresAt: Date.now() + 60_000,
      });
      const signIn = await service.handleCallback(
        `${APP_URL}/api/auth/oidc/callback?code=c&state=state-1`,
        'state-1',
      );

      expect(signIn).toEqual({ userId: 'user-1', redirectUrl: '/' });
      expect(sessions.signIn).not.toHaveBeenCalled();
    });

    it('keeps the provider sign-in from the callback', async () => {
      oidcStateService.getState.mockReturnValue({
        state: 'state-1',
        codeVerifier: 'verifier',
        expiresAt: Date.now() + 60_000,
      });
      oidcClientService.exchangeCodeForTokens.mockResolvedValueOnce({
        access_token: 'idp-token',
        id_token: 'id-token',
        claims: () => ({ sub: 'sub-1', sid: 'idp-session' }),
      });

      const signIn = await service.handleCallback(
        `${APP_URL}/api/auth/oidc/callback?code=c&state=state-1`,
        'state-1',
      );

      expect(signIn.provider).toEqual({
        idToken: 'id-token',
        sid: 'idp-session',
      });
    });

    it('checks two-factor before the web app gets a session', async () => {
      oidcStateService.consumeExchangeCode.mockReturnValue({
        userId: 'user-1',
        redirectUrl: '/notes',
      });
      twoFactor.gateSignIn.mockRejectedValueOnce(codeRequired());

      await expect(service.exchangeCode('code-1')).rejects.toThrow(
        UnauthorizedException,
      );
      expect(twoFactor.gateSignIn).toHaveBeenCalledWith('user-1', undefined);
      expect(sessions.signIn).not.toHaveBeenCalled();
    });

    it('checks two-factor before the phone app gets a session', async () => {
      twoFactor.gateSignIn.mockRejectedValueOnce(codeRequired());

      await expect(
        service.handleMobileCodeExchange('app-code', 'verifier'),
      ).rejects.toThrow(UnauthorizedException);
      expect(twoFactor.gateSignIn).toHaveBeenCalledWith('user-1', {
        idToken: 'id-token',
        sid: 'idp-session',
      });
      expect(sessions.signIn).not.toHaveBeenCalled();
    });

    it('signs in once nothing more is asked', async () => {
      const provider = { idToken: 'id-token', sid: 'idp-session' };
      oidcStateService.consumeExchangeCode.mockReturnValue({
        userId: 'user-1',
        redirectUrl: '/notes',
        provider,
      });

      await expect(service.exchangeCode('code-1')).resolves.toMatchObject({
        access_token: 'access',
        redirectUrl: '/notes',
      });
      expect(twoFactor.gateSignIn).toHaveBeenCalledWith('user-1', provider);
      expect(sessions.signIn).toHaveBeenCalledWith('user-1', provider);
    });
  });

  describe('mobile code exchange (#118)', () => {
    const codeOf = (error: unknown) =>
      ((error as HttpException).getResponse() as { code?: string }).code;

    it('redeems the phone code on the server and keeps the provider sign-in', async () => {
      const result = await service.handleMobileCodeExchange(
        'app-code',
        'verifier',
        'n-1',
        'https://idp.example.com',
      );

      expect(oidcClientService.exchangeMobileCode).toHaveBeenCalledWith(
        'app-code',
        'verifier',
        'n-1',
        'https://idp.example.com',
      );
      expect(result).toMatchObject({
        access_token: 'access',
        refresh_token: 'refresh',
        user: { id: 'user-1' },
      });
      expect(sessions.signIn).toHaveBeenCalledWith('user-1', {
        idToken: 'id-token',
        sid: 'idp-session',
      });
    });

    it('signs in without a provider sign-in when there is no ID token', async () => {
      oidcClientService.exchangeMobileCode.mockResolvedValueOnce({
        access_token: 'idp-token',
        claims: () => ({ sub: 'sub-1', email: 'pat@example.com' }),
      });

      await service.handleMobileCodeExchange('app-code', 'verifier');

      expect(sessions.signIn).toHaveBeenCalledWith('user-1', undefined);
    });

    it('rejects a missing code or verifier', async () => {
      await expect(
        service.handleMobileCodeExchange('', 'verifier'),
      ).rejects.toThrow(BadRequestException);
      await expect(
        service.handleMobileCodeExchange('code', ''),
      ).rejects.toThrow(BadRequestException);
    });

    it.each([
      [
        'a two-factor step',
        new UnauthorizedException({ code: 'TWO_FACTOR_REQUIRED' }),
      ],
      [
        'two-factor setup',
        new ForbiddenException({ code: 'TWO_FACTOR_SETUP_REQUIRED' }),
      ],
      [
        'a missing key',
        new ConflictException({ code: 'TWO_FACTOR_KEY_MISSING' }),
      ],
    ])('passes %s through unchanged', async (_, refusal) => {
      twoFactor.gateSignIn.mockRejectedValueOnce(refusal);

      await expect(
        service.handleMobileCodeExchange('app-code', 'verifier'),
      ).rejects.toBe(refusal);
      expect(sessions.signIn).not.toHaveBeenCalled();
    });

    it('reports a fault of its own as a sign-in failure, without its text', async () => {
      oidcClientService.exchangeMobileCode.mockRejectedValueOnce(
        new Error('secret internal detail'),
      );

      const error = await service
        .handleMobileCodeExchange('app-code', 'verifier')
        .catch((e: unknown) => e);

      expect(codeOf(error)).toBe('OIDC_SIGN_IN_FAILED');
      expect((error as HttpException).message).toBe(
        'Failed to complete the provider sign-in.',
      );
    });

    it('hands the provider error text on as a detail', async () => {
      // How openid-client reports an error answer from the token endpoint.
      const body = {
        error: 'invalid_client',
        error_description: 'Client authentication failed',
      };
      oidcClientService.exchangeMobileCode.mockRejectedValueOnce(
        Object.assign(
          new Error('server responded with an error in the response body'),
          { ...body, cause: body },
        ),
      );

      const error = (await service
        .handleMobileCodeExchange('app-code', 'verifier')
        .catch((e: unknown) => e)) as HttpException;

      expect(error.getResponse()).toMatchObject({
        code: 'OIDC_PROVIDER_ERROR',
        params: { detail: 'Client authentication failed' },
      });
    });

    it('rejects while the account still needs approval', async () => {
      oidcUserService.findOrCreateUser.mockResolvedValueOnce({
        status: UserStatus.pending,
        id: 'u1',
      });

      const error = await service
        .handleMobileCodeExchange('app-code', 'verifier', 'n-1')
        .catch((e: unknown) => e);

      expect(codeOf(error)).toBe('ACCOUNT_PENDING');
    });
  });

  describe('signing out of the provider', () => {
    it('gives the browser URL and the ID token', async () => {
      oidcClientService.signOutUrl.mockResolvedValueOnce(
        'https://idp.example.com/logout?id_token_hint=id-token',
      );

      await expect(
        service.providerSignOut({ idToken: 'id-token' }),
      ).resolves.toEqual({
        url: 'https://idp.example.com/logout?id_token_hint=id-token',
        idTokenHint: 'id-token',
      });
    });

    it('gives nothing for a session without a provider sign-in', async () => {
      await expect(service.providerSignOut(undefined)).resolves.toBeUndefined();
      expect(oidcClientService.signOutUrl).not.toHaveBeenCalled();
    });

    it('gives nothing when the provider has no sign-out page', async () => {
      oidcClientService.signOutUrl.mockResolvedValueOnce(undefined);

      await expect(
        service.providerSignOut({ idToken: 'id-token' }),
      ).resolves.toBeUndefined();
    });

    it('gives nothing while sign-out sync is off', async () => {
      oidcConfigService.getConfig.mockResolvedValueOnce({
        enabled: true,
        syncSignOut: false,
      });

      await expect(
        service.providerSignOut({ idToken: 'id-token' }),
      ).resolves.toBeUndefined();
      expect(oidcClientService.signOutUrl).not.toHaveBeenCalled();
    });

    it('gives nothing when the provider cannot be reached', async () => {
      oidcClientService.signOutUrl.mockRejectedValueOnce(new Error('down'));

      await expect(
        service.providerSignOut({ idToken: 'id-token' }),
      ).resolves.toBeUndefined();
    });
  });

  describe('back-channel sign-out', () => {
    it('ends the sessions of the named provider sign-in', async () => {
      oidcClientService.verifyLogoutToken.mockResolvedValueOnce({
        sub: 'sub-1',
        sid: 'idp-session',
      });
      oidcUserService.findIdBySubject.mockResolvedValueOnce('user-1');
      sessions.endProviderSessions.mockResolvedValueOnce(['user-1']);

      await service.handleBackChannelLogout('logout-token');

      expect(sessions.endProviderSessions).toHaveBeenCalledWith({
        sid: 'idp-session',
        userId: 'user-1',
      });
      expect(syncEvents.disconnect).toHaveBeenCalledWith('user-1');
    });

    it('ends every provider session of the person when there is no sid', async () => {
      oidcClientService.verifyLogoutToken.mockResolvedValueOnce({
        sub: 'sub-1',
      });
      oidcUserService.findIdBySubject.mockResolvedValueOnce('user-1');
      sessions.endProviderSessions.mockResolvedValueOnce(['user-1']);

      await service.handleBackChannelLogout('logout-token');

      expect(sessions.endProviderSessions).toHaveBeenCalledWith({
        sid: undefined,
        userId: 'user-1',
      });
    });

    it('does nothing for a person Anchor does not know', async () => {
      oidcClientService.verifyLogoutToken.mockResolvedValueOnce({
        sub: 'someone-else',
      });
      oidcUserService.findIdBySubject.mockResolvedValueOnce(undefined);

      await service.handleBackChannelLogout('logout-token');

      expect(sessions.endProviderSessions).not.toHaveBeenCalled();
      expect(syncEvents.disconnect).not.toHaveBeenCalled();
    });

    it('ends nothing while sign-out sync is off', async () => {
      oidcConfigService.getConfig.mockResolvedValueOnce({
        enabled: true,
        syncSignOut: false,
      });

      const error = await service
        .handleBackChannelLogout('logout-token')
        .catch((e: unknown) => e);

      expect(
        ((error as HttpException).getResponse() as { code?: string }).code,
      ).toBe('OIDC_SIGN_OUT_SYNC_OFF');
      expect(oidcClientService.verifyLogoutToken).not.toHaveBeenCalled();
      expect(sessions.endProviderSessions).not.toHaveBeenCalled();
    });

    it('turns down a token that fails the check', async () => {
      const refusal = new BadRequestException('bad token');
      oidcClientService.verifyLogoutToken.mockRejectedValueOnce(refusal);

      await expect(service.handleBackChannelLogout('forged')).rejects.toBe(
        refusal,
      );
      expect(sessions.endProviderSessions).not.toHaveBeenCalled();
    });
  });
});
