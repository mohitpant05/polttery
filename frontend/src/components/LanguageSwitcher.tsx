import { useTranslation } from 'react-i18next';
import { currentLanguage, LANGUAGES, setLanguage } from '../lib/i18n';
import type { LanguageCode } from '../lib/i18n';

export function LanguageSwitcher({ className = '' }: { className?: string }) {
  const { t, i18n } = useTranslation();
  // Re-read on every language change (i18n.language is a render dependency via useTranslation).
  const value = i18n.language ? currentLanguage() : 'en';
  return (
    <select
      aria-label={t('shell.language')}
      title={t('shell.language')}
      value={value}
      onChange={(e) => setLanguage(e.target.value as LanguageCode)}
      className={`min-h-10 rounded-[10px] border border-border bg-white px-2 text-[12.5px] font-semibold text-ink-2 ${className}`}
    >
      {LANGUAGES.map((l) => (
        <option key={l.code} value={l.code}>
          {l.label}
        </option>
      ))}
    </select>
  );
}
