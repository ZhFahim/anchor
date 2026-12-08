import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  BadRequestException,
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
import { UserStatus } from '../../generated/prisma/enums';

describe('OidcService redirects', () => {
  const APP_URL = 'https://notes.example.com';

  const oidcConfigService = {
    getAppUrl: vi.fn(() => APP_URL),
  };
  const oidcClientService = {
    generateState: vi.fn(() => 'state-1'),
    generatePKCE: vi.fn(() =>
      Promise.resolve({ codeVerifier: 'verifier', codeChallenge: 'challenge' }),
    ),
    buildAuthorizationUrl: vi.fn(() =>
      Promise.resolve('https://idp.example.com/authorize'),
    ),
    exchangeCodeForTokens: vi.fn(() =>
      Promise.resolve({
        access_token: 'idp-token',
        claims: () => ({ sub: 'sub-1', email: 'pat@example.com' }),
      }),
    ),
    exchangeMobileCode: vi.fn(() =>
      Promise.resolve({
        access_token: 'idp-token',
        id_token: 'id-token',
        claims: () => ({ sub: 'sub-1', email: 'pat@example.com' }),
      }),
    ),
    fetchUserInfo: vi.fn(() =>
      Promise.resolve({ sub: 'sub-1', email: 'pat@example.com', name: 'Pat' }),
    ),
  };
  const oidcStateService = {
    storeState: vi.fn<OidcStateService['storeState']>(),
    getState: vi.fn(),
    deleteState: vi.fn(),
    storeExchangeResult: vi.fn(),
    consumeExchangeCode: vi.fn(),
  };
  const oidcUserService = {
    findOrCreateUser: vi.fn(() =>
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
  };
  const twoFactor = {
    gateSignIn: vi.fn<TwoFactorService['gateSignIn']>(),
  };

  let service: OidcService;

  beforeEach(() => {
    vi.clearAllMocks();
    vi.spyOn(Logger.prototype, 'warn').mockImplementation(() => {});
    service = new OidcService(
      sessions as unknown as SessionService,
      oidcConfigService as unknown as OidcConfigService,
      oidcClientService as unknown as OidcClientService,
      oidcStateService as unknown as OidcStateService,
      oidcUserService as unknown as OidcUserService,
      twoFactor as unknown as TwoFactorService,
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

    it('checks two-factor before the web app gets a session', async () => {
      oidcStateService.consumeExchangeCode.mockReturnValue({
        userId: 'user-1',
        redirectUrl: '/notes',
      });
      twoFactor.gateSignIn.mockRejectedValueOnce(codeRequired());

      await expect(service.exchangeCode('code-1')).rejects.toThrow(
        UnauthorizedException,
      );
      expect(twoFactor.gateSignIn).toHaveBeenCalledWith('user-1');
      expect(sessions.signIn).not.toHaveBeenCalled();
    });

    it('checks two-factor before the phone app gets a session', async () => {
      twoFactor.gateSignIn.mockRejectedValueOnce(codeRequired());

      await expect(service.exchangeMobileToken('idp-token')).rejects.toThrow(
        UnauthorizedException,
      );
      expect(twoFactor.gateSignIn).toHaveBeenCalledWith('user-1');
      expect(sessions.signIn).not.toHaveBeenCalled();
    });

    it('signs in once nothing more is asked', async () => {
      oidcStateService.consumeExchangeCode.mockReturnValue({
        userId: 'user-1',
        redirectUrl: '/notes',
      });

      await expect(service.exchangeCode('code-1')).resolves.toMatchObject({
        access_token: 'access',
        redirectUrl: '/notes',
      });
      expect(sessions.signIn).toHaveBeenCalledWith('user-1');
    });
  });

  describe('mobile code exchange (#118)', () => {
    it('redeems an app-issued code server-side and issues Anchor tokens', async () => {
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
      expect(result.access_token).toBe('access');
      expect(result.refresh_token).toBe('refresh');
      expect(result.user).toMatchObject({ id: 'user-1' });
      // The IdP id token rides along so the app can end the provider session.
      expect(result.id_token).toBe('id-token');
    });

    it('checks two-factor before the exchanged code gets a session', async () => {
      twoFactor.gateSignIn.mockRejectedValueOnce(
        new UnauthorizedException({ code: 'TWO_FACTOR_REQUIRED' }),
      );

      await expect(
        service.handleMobileCodeExchange('app-code', 'verifier'),
      ).rejects.toThrow(UnauthorizedException);
      expect(twoFactor.gateSignIn).toHaveBeenCalledWith('user-1');
      expect(sessions.signIn).not.toHaveBeenCalled();
    });

    it('rejects a missing code or verifier', async () => {
      await expect(
        service.handleMobileCodeExchange('', 'verifier'),
      ).rejects.toThrow(BadRequestException);
      await expect(
        service.handleMobileCodeExchange('code', ''),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects a plain failure as a sign-in failure, like the web flow', async () => {
      oidcClientService.exchangeMobileCode = vi.fn(() =>
        Promise.reject(new Error('provider is down')),
      );
      await expect(
        service.handleMobileCodeExchange('app-code', 'verifier'),
      ).rejects.toSatisfy((error: unknown) => {
        const body = (error as HttpException).getResponse() as {
          code?: string;
        };
        return (
          body.code === 'OIDC_SIGN_IN_FAILED' &&
          (error as HttpException).message === 'provider is down'
        );
      });
    });

    it('flags provider-side errors with the provider error code', async () => {
      oidcClientService.exchangeMobileCode = vi.fn(() =>
        Promise.reject(
          Object.assign(new Error('bad response'), {
            cause: new Error('fetch failed'),
          }),
        ),
      );
      await expect(
        service.handleMobileCodeExchange('app-code', 'verifier'),
      ).rejects.toSatisfy((error: unknown) => {
        const body = (error as HttpException).getResponse() as {
          code?: string;
        };
        return (
          body.code === 'OIDC_PROVIDER_ERROR' &&
          (error as HttpException).message ===
            'OIDC provider error: bad response'
        );
      });
    });

    it('answers without an id_token when the provider issues none', async () => {
      oidcClientService.exchangeMobileCode = vi.fn(() =>
        Promise.resolve({
          access_token: 'idp-token',
          claims: () => ({ sub: 'sub-1', email: 'pat@example.com' }),
        }),
      ) as typeof oidcClientService.exchangeMobileCode;

      const result = await service.handleMobileCodeExchange(
        'app-code',
        'verifier',
        'n-1',
      );

      expect(result.id_token).toBeUndefined();
      expect(result.access_token).toBe('access');
    });

    it('rejects while the account still needs approval', async () => {
      oidcUserService.findOrCreateUser = vi.fn(() =>
        Promise.resolve({ status: UserStatus.pending, id: 'u1' }),
      ) as unknown as typeof oidcUserService.findOrCreateUser;

      await expect(
        service.handleMobileCodeExchange('app-code', 'verifier', 'n-1'),
      ).rejects.toSatisfy(
        (error: unknown) =>
          ((error as HttpException).getResponse() as { code?: string }).code ===
          'ACCOUNT_PENDING',
      );
    });
  });
});
