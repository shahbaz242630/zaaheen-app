import { describe, expect, it } from 'vitest';
import { isRightToLeft, resolveLocale } from './locale.ts';

describe('resolveLocale', () => {
  it.each([
    [['ar-AE', 'en-GB'], 'ar'],
    [['ur-PK', 'ar_SA'], 'ar'],
    [['en-US'], 'en'],
    [['fr-FR'], 'en'],
    [[], 'en'],
  ])('resolves %j to %s', (tags, expected) => {
    expect(resolveLocale(tags)).toBe(expected);
  });
});

describe('isRightToLeft', () => {
  it('is true only for Arabic', () => {
    expect(isRightToLeft('ar')).toBe(true);
    expect(isRightToLeft('en')).toBe(false);
  });
});
