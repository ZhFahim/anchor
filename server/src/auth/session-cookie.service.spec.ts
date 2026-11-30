import { describe, it, expect } from 'vitest';
import { JwtService } from '@nestjs/jwt';
import { SessionCookieService } from './session-cookie.service';

describe('SessionCookieService', () => {
  const service = new SessionCookieService(
    new JwtService({ secret: 'test-secret' }),
    { appUrl: 'http://localhost:3000' } as never,
  );

  it('signs and verifies a session token', () => {
    const token = service.sign('u1');
    expect(service.verify(token)).toEqual({ userId: 'u1' });
  });

  it('rejects a token that is not a session', () => {
    const jwt = new JwtService({ secret: 'test-secret' });
    const access = jwt.sign({ sub: 'u1' });
    expect(service.verify(access)).toBeNull();
  });

  it('extracts the session cookie from the Cookie header', () => {
    const req = {
      headers: {
        cookie: `other=1; anchor_session=${encodeURIComponent(service.sign('u1'))}`,
      },
    } as unknown as Parameters<typeof service.extract>[0];
    const token = service.extract(req);
    expect(token).toBeTruthy();
    expect(service.verify(token ?? '')).toEqual({ userId: 'u1' });
  });

  it('returns null when there is no session cookie', () => {
    const req = {
      headers: { cookie: 'other=1' },
    } as unknown as Parameters<typeof service.extract>[0];
    expect(service.extract(req)).toBeNull();
  });

  it('returns null on malformed percent-encoding instead of throwing', () => {
    const req = {
      headers: { cookie: 'anchor_session=%E0%A4%A' },
    } as unknown as Parameters<typeof service.extract>[0];
    expect(service.extract(req)).toBeNull();
  });
});
