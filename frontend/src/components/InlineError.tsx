import { useTranslation } from 'react-i18next';
import { Button } from './Button';

/** Inline, non-blocking error with an optional retry. `title` is already translated by the caller. */
export function InlineError({ title, message, onRetry }: { title: string; message: string; onRetry?: () => void }) {
  const { t } = useTranslation();
  return (
    <div
      role="alert"
      className="mb-3 flex flex-wrap items-center justify-between gap-2 rounded-[16px] border border-critical/30 bg-critical/5 p-3.5 text-[12.5px]"
    >
      <div className="min-w-0">
        <div className="font-bold text-[#b4231f]">{title}</div>
        <div className="text-ink-2">{message}</div>
      </div>
      {onRetry && <Button onClick={onRetry}>{t('common.retry')}</Button>}
    </div>
  );
}
