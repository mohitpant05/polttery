import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import en from '../locales/en.json';
import gu from '../locales/gu.json';
import hi from '../locales/hi.json';

/** Native-script names: a language picker must be readable by someone who cannot read the current UI language. */
export const LANGUAGES = [
  { code: 'en', label: 'English' },
  { code: 'hi', label: 'हिन्दी' },
  { code: 'gu', label: 'ગુજરાતી' },
] as const;

export type LanguageCode = (typeof LANGUAGES)[number]['code'];

const STORAGE_KEY = 'farmops.language';
const DEFAULT_LANGUAGE: LanguageCode = 'en';

function isSupported(code: string | null): code is LanguageCode {
  return LANGUAGES.some((l) => l.code === code);
}

// TODO(settings): a tenant-default language does not exist yet; until it does,
// the only inputs are the user's own saved choice and English.
function initialLanguage(): LanguageCode {
  try {
    const saved = window.localStorage.getItem(STORAGE_KEY);
    if (isSupported(saved)) return saved;
  } catch {
    // Storage can be blocked (private mode); fall through to the default.
  }
  return DEFAULT_LANGUAGE;
}

void i18n.use(initReactI18next).init({
  resources: {
    en: { translation: en },
    hi: { translation: hi },
    gu: { translation: gu },
  },
  lng: initialLanguage(),
  fallbackLng: DEFAULT_LANGUAGE,
  // React already escapes rendered text.
  interpolation: { escapeValue: false },
});

i18n.on('languageChanged', (lng) => {
  document.documentElement.lang = lng;
});
document.documentElement.lang = i18n.language;

export function setLanguage(code: LanguageCode): void {
  void i18n.changeLanguage(code);
  try {
    window.localStorage.setItem(STORAGE_KEY, code);
  } catch {
    // Not persisted; the choice still applies for this session.
  }
}

export function currentLanguage(): LanguageCode {
  const lng = i18n.resolvedLanguage ?? i18n.language;
  return isSupported(lng) ? lng : DEFAULT_LANGUAGE;
}

export default i18n;
