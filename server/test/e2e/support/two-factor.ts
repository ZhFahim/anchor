import request from 'supertest';
import { vi } from 'vitest';
import { base32Decode, totpCode } from 'src/auth/two-factor/totp.util';
import { Actor } from './actor';
import { bodyOf } from './http';
import type { E2EApp } from './app';

export interface Tokens {
  access_token: string;
  refresh_token: string;
}

/** A code that is valid now, and a step later each time it is asked for. */
export class Authenticator {
  private readonly secret: Buffer;

  constructor(base32Secret: string) {
    this.secret = base32Decode(base32Secret);
  }

  /** Moves the clock one step on so the code was never used before. */
  next(): string {
    vi.setSystemTime(Date.now() + 31_000);
    return totpCode(this.secret, Date.now());
  }

  current(): string {
    return totpCode(this.secret, Date.now());
  }
}

/** Turns an authenticator on for `actor`; returns what the person would keep. */
export async function enableTotp(
  ctx: E2EApp,
  actor: Actor,
  password = 'password-123',
) {
  const setup = bodyOf<{ secret: string; otpauthUri: string }>(
    await actor.http.post('/api/auth/2fa/setup').send({ password }).expect(200),
  );
  const authenticator = new Authenticator(setup.secret);
  const enabled = bodyOf<{ recoveryCodes: string[] } & Tokens>(
    await actor.http
      .post('/api/auth/2fa/enable')
      .send({ code: authenticator.current() })
      .expect(200),
  );
  // Turning it on signs out everywhere; the apps keep the pair handed back.
  actor.useToken(enabled.access_token);
  return { authenticator, ...enabled, secret: setup.secret };
}

export const passwordLogin = (
  ctx: E2EApp,
  email: string,
  password = 'password-123',
) => request(ctx.http).post('/api/auth/login').send({ email, password });
