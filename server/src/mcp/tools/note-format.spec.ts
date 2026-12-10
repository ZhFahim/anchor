import { describe, expect, it } from 'vitest';
import { IMPORT_ALLOWED_BACKGROUNDS } from '../../import-export/constants/import.constants';
import { BACKGROUNDS, backgroundOf } from './note-format';

describe('backgrounds', () => {
  it('offers every background the apps have', () => {
    expect(new Set(Object.values(BACKGROUNDS))).toEqual(
      IMPORT_ALLOWED_BACKGROUNDS,
    );
  });

  it('names a stored background, and nothing for an unknown one', () => {
    expect(backgroundOf({ background: 'color_dark_blue' })).toBe('indigo');
    expect(backgroundOf({ background: 'pattern_dots' })).toBe('dots');
    expect(backgroundOf({ background: null })).toBeNull();
    expect(backgroundOf({ background: 'color_unknown' })).toBeNull();
  });
});
