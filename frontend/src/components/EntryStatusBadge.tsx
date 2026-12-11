import { useTranslation } from 'react-i18next';
import type { EntryStatus } from '../lib/demoStore';
import { CheckIcon } from './icons';

const STYLE: Record<EntryStatus, string> = {
  pending: 'bg-warning/20 text-[#8a5a00]',
  approved: 'bg-good/15 text-[#0a7a2f]',
  rejected: 'bg-critical/10 text-[#b4231f]',
};

export function EntryStatusBadge({ status }: { status: EntryStatus }) {
  const { t } = useTranslation();
  return (
    <span className={`inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10.5px] font-bold uppercase tracking-wide ${STYLE[status]}`}>
      {status === 'approved' && <CheckIcon className="size-3" />}
      {t(`entry.status.${status}`)}
    </span>
  );
}
