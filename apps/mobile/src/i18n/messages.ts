import type { Locale } from '@zaaheen/shared';

const en = {
  appName: 'Zaaheen App',
  tagline: 'Important dates and documents, handled early.',
} as const;

export type Messages = Record<keyof typeof en, string>;

// Arabic here is a draft until a native speaker reviews it.
const ar: Messages = {
  appName: 'تطبيق ذهين',
  tagline: 'تواريخك ومستنداتك المهمة، قبل موعدها.',
};

export const messages: Record<Locale, Messages> = { en, ar };
