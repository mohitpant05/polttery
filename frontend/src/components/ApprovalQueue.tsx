import { useState } from 'react';
import { Trans, useTranslation } from 'react-i18next';
import { useAuth } from '../lib/auth';
import { useDemoStore } from '../lib/demoStore';
import { ENTRY_TYPE_KEY, ENTRY_UNIT_KEY } from '../lib/entryLabels';
import { Truncate } from './Truncate';

export function ApprovalQueue() {
  const { t } = useTranslation();
  const { state } = useAuth();
  const { entries, reviewEntry } = useDemoStore();
  const [rejectingId, setRejectingId] = useState<string | null>(null);
  const [reason, setReason] = useState('');

  const pending = entries.filter((e) => e.status === 'pending');
  const decided = entries.filter((e) => e.status !== 'pending').slice(0, 4);

  const reviewer = state.status === 'authenticated' ? state.user : null;

  function approve(id: string) {
    if (!reviewer) return;
    reviewEntry(id, 'approved', reviewer.userId, reviewer.displayName);
  }

  function confirmReject(id: string) {
    if (!reviewer) return;
    reviewEntry(id, 'rejected', reviewer.userId, reviewer.displayName, reason.trim() || t('approvals.defaultRejectionReason'));
    setRejectingId(null);
    setReason('');
  }

  return (
    <div className="flex flex-col gap-3">
      {pending.length === 0 && <p className="text-[12.5px] text-ink-muted">{t('approvals.empty')}</p>}
      {pending.map((entry) => (
        <div key={entry.id} className="rounded-[14px] border border-border bg-page-2 p-3">
          <div className="flex flex-wrap items-start justify-between gap-2">
            <div className="min-w-0 text-[12.5px] text-ink-2">
              <span className="font-bold text-ink">{t(ENTRY_TYPE_KEY[entry.type])}</span> ·{' '}
              {t('entry.quantityLine', { quantity: entry.quantity.toLocaleString('en-IN'), unit: t(ENTRY_UNIT_KEY[entry.type]) })}
              <div className="mt-0.5 text-[11.5px] text-ink-muted">
                <Truncate text={entry.farm} max={18} /> · {entry.shed} · {entry.batch}
              </div>
              <div className="mt-0.5 text-[11.5px] text-ink-muted">
                <Trans
                  i18nKey="approvals.submittedBy"
                  components={{ name: <Truncate text={entry.submittedByName} max={16} /> }}
                />
                {entry.note && <> {t('approvals.note', { note: entry.note })}</>}
              </div>
            </div>
            <span className="rounded-full bg-warning/20 px-2 py-0.5 text-[10px] font-bold uppercase tracking-wide text-[#8a5a00]">
              {t('approvals.pending')}
            </span>
          </div>

          {rejectingId === entry.id ? (
            <div className="mt-2.5 flex flex-col gap-2">
              <textarea
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                placeholder={t('approvals.reasonPlaceholder')}
                rows={2}
                className="w-full rounded-[10px] border border-border bg-white p-2 text-[12px]"
              />
              <div className="flex gap-2">
                <button
                  type="button"
                  onClick={() => confirmReject(entry.id)}
                  className="rounded-[9px] bg-critical px-3 py-1.5 text-[12px] font-bold text-white"
                >
                  {t('approvals.confirmReject')}
                </button>
                <button
                  type="button"
                  onClick={() => setRejectingId(null)}
                  className="rounded-[9px] border border-border px-3 py-1.5 text-[12px] font-semibold text-ink-2"
                >
                  {t('common.cancel')}
                </button>
              </div>
            </div>
          ) : (
            <div className="mt-2.5 flex gap-2">
              <button
                type="button"
                onClick={() => approve(entry.id)}
                className="rounded-[9px] bg-good px-3 py-1.5 text-[12px] font-bold text-white"
              >
                {t('approvals.approve')}
              </button>
              <button
                type="button"
                onClick={() => setRejectingId(entry.id)}
                className="rounded-[9px] border border-border px-3 py-1.5 text-[12px] font-semibold text-ink-2"
              >
                {t('approvals.reject')}
              </button>
            </div>
          )}
        </div>
      ))}

      {decided.length > 0 && (
        <div className="mt-1 border-t border-border pt-3">
          <div className="mb-1.5 text-[11px] font-semibold uppercase tracking-wide text-ink-muted">{t('approvals.recentlyReviewed')}</div>
          <div className="flex flex-col gap-1.5">
            {decided.map((entry) => (
              <div key={entry.id} className="flex items-center justify-between gap-2 text-[12px] text-ink-2">
                <span className="min-w-0 truncate">
                  {t(ENTRY_TYPE_KEY[entry.type])} · {entry.quantity.toLocaleString('en-IN')} — <Truncate text={entry.farm} max={14} />
                </span>
                <span className={entry.status === 'approved' ? 'font-bold text-good' : 'font-bold text-critical'}>
                  {t(entry.status === 'approved' ? 'entry.status.approved' : 'entry.status.rejected')}
                </span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
