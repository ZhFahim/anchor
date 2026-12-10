import { describe, expect, it } from 'vitest';
import { TokenAccess } from '../../generated/prisma/enums';
import { requestedAccess, scopeOf } from './oauth.constants';

describe('requestedAccess', () => {
  it.each([
    [undefined, TokenAccess.readWrite],
    ['', TokenAccess.readWrite],
    ['notes:read notes:write', TokenAccess.readWrite],
    ['notes:write', TokenAccess.readWrite],
    ['notes:read', TokenAccess.readOnly],
    ['  notes:read  ', TokenAccess.readOnly],
    ['something:else', TokenAccess.readOnly],
  ])('reads %j as %s', (scope, access) => {
    expect(requestedAccess(scope)).toBe(access);
  });
});

describe('scopeOf', () => {
  it('names the scopes an access level carries', () => {
    expect(scopeOf(TokenAccess.readOnly)).toBe('notes:read');
    expect(scopeOf(TokenAccess.readWrite)).toBe('notes:read notes:write');
  });
});
