import { Inject, Injectable } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import type { Request, Response } from 'express';
import { AppConfig } from '../config/configuration';

const COOKIE_NAME = 'anchor_session';
const COOKIE_TTL_MS = 30 * 24 * 60 * 60 * 1000; // 30 days
const COOKIE_TTL_SECONDS = COOKIE_TTL_MS / 1000;

/**
 * The browser session cookie that lets the OAuth consent screen resolve the
 * resource owner from a top-level browser navigation (where no Authorization
 * header is present). It is an HttpOnly cookie signed with the app's JWT
 * secret, carrying a `kind: 'session'` claim so it can never be used as a
 * bearer access token.
 */
@Injectable()
export class SessionCookieService {
  constructor(
    private readonly jwtService: JwtService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  private get secure(): boolean {
    return this.appConfig.appUrl.startsWith('https://');
  }

  sign(userId: string): string {
    return this.jwtService.sign(
      { sub: userId, kind: 'session' },
      // The JWT must outlive the cookie's own maxAge, not the access-token TTL.
      { expiresIn: COOKIE_TTL_SECONDS },
    );
  }

  verify(token: string): { userId: string } | null {
    try {
      const payload = this.jwtService.verify<{
        sub?: string;
        kind?: string;
      }>(token);
      if (
        payload?.kind !== 'session' ||
        typeof payload.sub !== 'string' ||
        !payload.sub
      ) {
        return null;
      }
      return { userId: payload.sub };
    } catch {
      return null;
    }
  }

  /**
   * The user an access token minted by this server belongs to. Used to
   * re-issue the session cookie after a refresh, where the token pair no
   * longer carries the user; decode (not verify) is enough because the
   * token came from our own refresh in the same request.
   */
  ownerOf(accessToken: string): string | null {
    try {
      const payload = this.jwtService.decode<{ sub?: string }>(accessToken);
      return typeof payload?.sub === 'string' && payload.sub
        ? payload.sub
        : null;
    } catch {
      return null;
    }
  }

  extract(req: Request): string | null {
    const header = req.headers.cookie;
    if (!header) return null;
    for (const part of header.split(';')) {
      const [name, ...rest] = part.trim().split('=');
      if (name === COOKIE_NAME) {
        const value = rest.join('=');
        if (!value) return null;
        try {
          return decodeURIComponent(value);
        } catch {
          return null;
        }
      }
    }
    return null;
  }

  set(res: Response, userId: string): void {
    res.cookie(COOKIE_NAME, this.sign(userId), {
      httpOnly: true,
      sameSite: 'lax',
      secure: this.secure,
      path: '/',
      maxAge: COOKIE_TTL_MS,
    });
  }

  clear(res: Response): void {
    res.clearCookie(COOKIE_NAME, {
      httpOnly: true,
      sameSite: 'lax',
      secure: this.secure,
      path: '/',
    });
  }
}
