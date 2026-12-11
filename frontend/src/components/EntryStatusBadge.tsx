import type { EntryStatus } from '../lib/demoStore';
import { CheckIcon } from './icons';

const STYLE: Record<EntryStatus, { label: string; className: string }> = {
  pending: { label: 'Pending review', className: 'bg-warning/20 text-[#8a5a00]' },
  approved: { label: 'Approved', className: 'bg-good/15 text-[#0a7a2f]' },
  rejected: { label: 'Rejected', className: 'bg-critical/10 text-[#b4231f]' },
};

export function EntryStatusBadge({ status }: { status: EntryStatus }) {
  const { label, className } = STYLE[status];
  return (
    <span className={`inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10.5px] font-bold uppercase tracking-wide ${className}`}>
      {status === 'approved' && <CheckIcon className="size-3" />}
      {label}
    </span>
  );
}
