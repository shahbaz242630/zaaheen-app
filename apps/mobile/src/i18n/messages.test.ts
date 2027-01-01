import { SUPPORTED_LOCALES } from '@zaaheen/shared';
import { describe, expect, it } from 'vitest';
import { messages } from './messages.ts';

describe('messages', () => {
  it.each(SUPPORTED_LOCALES)('has no blank text in %s', (locale) => {
    for (const text of Object.values(messages[locale])) expect(text.trim()).not.toBe('');
  });
});
