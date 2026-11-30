import { Injectable } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import type { Request, Response } from 'express';

const COOKIE_NAME = 'anchor_session';
const COOKIE_TTL_MS = 30 * 24 * 60 * 60 * 1000; // 30 days

const cookieOptions = () => ({
  httpOnly: true,
  sameSite: 'lax' as const,
  secure: process.env.NODE_ENV === 'production',
  path: '/',
});

/**
 * The browser session cookie that lets the OAuth consent screen resolve the
 * resource owner from a top-level browser navigation (where no Authorization
 * header is present). It is a short-lived HttpOnly cookie signed with the
 * app's JWT secret, carrying a `kind: 'session'` claim so it can never be used
 * as a bearer access token.
 */
@Injectable()
export class SessionCookieService {
  constructor(private readonly jwtService: JwtService) {}

  sign(userId: string): string {
    return this.jwtService.sign({ sub: userId, kind: 'session' });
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

  extract(req: Request): string | null {
    const header = req.headers.cookie;
    if (!header) return null;
    for (const part of header.split(';')) {
      const [name, ...rest] = part.trim().split('=');
      if (name === COOKIE_NAME) {
        const value = rest.join('=');
        return value ? decodeURIComponent(value) : null;
      }
    }
    return null;
  }

  set(res: Response, userId: string): void {
    res.cookie(COOKIE_NAME, this.sign(userId), {
      ...cookieOptions(),
      maxAge: COOKIE_TTL_MS,
    });
  }

  clear(res: Response): void {
    res.clearCookie(COOKIE_NAME, cookieOptions());
  }
}
