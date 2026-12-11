import 'i18next';
import type en from './locales/en.json';

// Typing resources from the English file makes a mistyped or missing key a
// compile error. hi/gu parity with en is enforced by scripts/check-locales.mjs.
declare module 'i18next' {
  interface CustomTypeOptions {
    defaultNS: 'translation';
    resources: { translation: typeof en };
  }
}
