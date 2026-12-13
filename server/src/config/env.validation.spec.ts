import { describe, expect, it } from 'vitest';
import 'reflect-metadata';
import { validate } from './env.validation';

describe('validate (environment)', () => {
  const base = {
    DATABASE_URL: 'postgresql://anchor:password@localhost:5432/anchor',
    JWT_SECRET: 'a-sufficiently-long-secret',
  };

  it('accepts a minimal valid config and applies defaults', () => {
    const config = validate({ ...base });

    expect(config.DATABASE_URL).toBe(base.DATABASE_URL);
    expect(config.NODE_ENV).toBe('development');
    expect(config.PORT).toBe(3001);
  });

  it('coerces a numeric-string PORT to a number', () => {
    expect(validate({ ...base, PORT: '8080' }).PORT).toBe(8080);
  });

  it('ignores unrelated environment variables', () => {
    expect(() =>
      validate({ ...base, PATH: '/usr/bin', HOME: '/root' }),
    ).not.toThrow();
  });

  it('treats an empty TOTP_ENCRYPTION_KEY as not set, but rejects a malformed one', () => {
    expect(
      validate({ ...base, TOTP_ENCRYPTION_KEY: '' }).TOTP_ENCRYPTION_KEY,
    ).toBeUndefined();
    expect(() =>
      validate({ ...base, TOTP_ENCRYPTION_KEY: 'too-short' }),
    ).toThrow(/TOTP_ENCRYPTION_KEY/);
    expect(
      validate({
        ...base,
        TOTP_ENCRYPTION_KEY: 'MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=',
      }).TOTP_ENCRYPTION_KEY,
    ).toBeDefined();
  });

  it('throws when DATABASE_URL is missing', () => {
    expect(() => validate({ JWT_SECRET: base.JWT_SECRET })).toThrow(
      /DATABASE_URL/,
    );
  });

  it('throws when JWT_SECRET is missing', () => {
    expect(() => validate({ DATABASE_URL: base.DATABASE_URL })).toThrow(
      /JWT_SECRET/,
    );
  });

  it('throws when JWT_SECRET is shorter than 16 characters', () => {
    expect(() => validate({ ...base, JWT_SECRET: 'too-short' })).toThrow(
      /at least 16 characters/,
    );
  });

  it('rejects an out-of-range PORT', () => {
    expect(() => validate({ ...base, PORT: '70000' })).toThrow(/PORT/);
  });

  it('rejects an unknown NODE_ENV', () => {
    expect(() => validate({ ...base, NODE_ENV: 'staging' })).toThrow(
      /NODE_ENV/,
    );
  });

  it('accepts a valid USER_SIGNUP and rejects an invalid one', () => {
    expect(() => validate({ ...base, USER_SIGNUP: 'review' })).not.toThrow();
    expect(() => validate({ ...base, USER_SIGNUP: 'nope' })).toThrow(
      /USER_SIGNUP/,
    );
  });

  it('treats an empty MCP_ENABLED as not set, but rejects anything except true or false', () => {
    expect(validate({ ...base, MCP_ENABLED: '' }).MCP_ENABLED).toBeUndefined();
    expect(validate({ ...base, MCP_ENABLED: 'true' }).MCP_ENABLED).toBe('true');
    expect(() => validate({ ...base, MCP_ENABLED: 'yes' })).toThrow(
      /MCP_ENABLED/,
    );
  });
});
