import { useState } from 'react';
import type { FormEvent } from 'react';
import { EntryStatusBadge } from '../components/EntryStatusBadge';
import { CheckIcon, EggsIcon, HealthIcon } from '../components/icons';
import { PageHeader } from '../components/PageHeader';
import { Truncate } from '../components/Truncate';
import { assignmentParts } from '../lib/assignment';
import { useAuth } from '../lib/auth';
import { BATCH_OPTIONS } from '../lib/demoData';
import { demoAssignmentFor } from '../lib/demoAssignment';
import { useDemoStore } from '../lib/demoStore';
import type { EntryType, WorkerEntry as WorkerEntryRecord } from '../lib/demoStore';
import { ENTRY_TYPE_LABEL, ENTRY_UNIT } from '../lib/entryLabels';
import { formatCount, formatDateTime } from '../lib/format';

type Props = { initialAction?: EntryType };

type Draft = { batch: string; quantity: string; note: string };

const MAX_QUANTITY: Record<EntryType, number> = { egg_collection: 100000, mortality: 5000 };

const ACTIONS: { type: EntryType; title: string; hint: string; tone: string; Icon: typeof EggsIcon }[] = [
  { type: 'egg_collection', title: 'Record egg collection', hint: 'Count eggs collected from your shed', tone: 'from-mint-from to-mint-to', Icon: EggsIcon },
  { type: 'mortality', title: 'Record mortality', hint: 'Report birds found dead', tone: 'from-blush-from to-blush-to', Icon: HealthIcon },
];

const emptyDraft: Draft = { batch: BATCH_OPTIONS[0], quantity: '', note: '' };

const FIELD = 'min-h-12 w-full rounded-[12px] border border-border bg-white px-3 text-base text-ink';

export function WorkerEntry({ initialAction }: Props) {
  const { state } = useAuth();
  const { entries, submitEntry } = useDemoStore();
  const user = state.status === 'authenticated' ? state.user : null;
  const [farm, shed] = assignmentParts(demoAssignmentFor(user?.roles ?? []));
  const [action, setAction] = useState<EntryType | null>(initialAction ?? null);
  const [draft, setDraft] = useState<Draft>(emptyDraft);
  const [error, setError] = useState<string | null>(null);
  const [submitted, setSubmitted] = useState<{ type: EntryType; quantity: number } | null>(null);

  const mine = user ? entries.filter((e) => e.submittedBy === user.userId) : [];

  function open(type: EntryType, prefill: Draft = emptyDraft) {
    setAction(type);
    setDraft(prefill);
    setError(null);
    setSubmitted(null);
  }

  function close() {
    setAction(null);
    setSubmitted(null);
    setError(null);
  }

  function resubmit(entry: WorkerEntryRecord) {
    open(entry.type, { batch: entry.batch, quantity: String(entry.quantity), note: entry.note });
    window.scrollTo({ top: 0 });
  }

  function onSubmit(e: FormEvent) {
    e.preventDefault();
    if (!action || !user) return;
    const quantity = Number(draft.quantity);
    const max = MAX_QUANTITY[action];
    if (draft.quantity.trim() === '' || !Number.isInteger(quantity) || quantity < 1 || quantity > max) {
      setError(`Enter a whole number from 1 to ${max.toLocaleString('en-IN')}.`);
      return;
    }
    submitEntry({
      type: action,
      farm,
      shed,
      batch: draft.batch,
      quantity,
      note: draft.note.trim(),
      submittedBy: user.userId,
      submittedByName: user.displayName,
    });
    setSubmitted({ type: action, quantity });
    setError(null);
  }

  return (
    <div className="mx-auto max-w-xl">
      <PageHeader title={`Hello, ${(user?.displayName ?? '').split(' ')[0]}`} subtitle={`${farm} · ${shed}`} />

      <p className="mb-3 rounded-[12px] bg-page-2 px-3 py-2 text-[11.5px] text-ink-muted">
        Demo mode: entries are kept in this browser session only and are not saved to the server.
      </p>

      {submitted && action ? (
        <div role="status" className="mb-4 rounded-[22px] border border-good/30 bg-good/10 p-4">
          <div className="flex items-center gap-2 text-[15px] font-extrabold text-[#0a7a2f]">
            <CheckIcon className="size-5" />
            Submitted — awaiting supervisor approval
          </div>
          <p className="mt-1 text-[12.5px] text-ink-2">
            {ENTRY_TYPE_LABEL[submitted.type]}: {formatCount(submitted.quantity)} {ENTRY_UNIT[submitted.type]}
          </p>
          <div className="mt-3 flex flex-col gap-2 sm:flex-row">
            <button type="button" onClick={() => open(submitted.type)} className="min-h-12 flex-1 rounded-[12px] bg-accent px-4 text-[14px] font-bold text-white">
              Record another
            </button>
            <button type="button" onClick={close} className="min-h-12 flex-1 rounded-[12px] border border-border bg-white px-4 text-[14px] font-semibold text-ink-2">
              Done
            </button>
          </div>
        </div>
      ) : action ? (
        <form onSubmit={onSubmit} noValidate className="mb-4 flex flex-col gap-3.5 rounded-[22px] border border-border bg-surface p-4 shadow-[0_1px_2px_rgba(23,21,34,0.04),0_12px_32px_-12px_rgba(23,21,34,0.14)]">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-[16px] font-extrabold">{ENTRY_TYPE_LABEL[action]}</h2>
            <button type="button" onClick={close} title="Cancel and go back" className="min-h-10 rounded-[10px] px-3 text-[12.5px] font-semibold text-ink-2">
              Cancel
            </button>
          </div>

          <dl className="grid grid-cols-2 gap-2 text-[12.5px]">
            <div className="min-w-0 rounded-[12px] bg-page-2 px-3 py-2">
              <dt className="text-[10.5px] font-semibold uppercase tracking-wide text-ink-muted">Farm</dt>
              <dd className="font-semibold"><Truncate text={farm} max={18} /></dd>
            </div>
            <div className="min-w-0 rounded-[12px] bg-page-2 px-3 py-2">
              <dt className="text-[10.5px] font-semibold uppercase tracking-wide text-ink-muted">Shed</dt>
              <dd className="font-semibold"><Truncate text={shed} /></dd>
            </div>
          </dl>

          <label className="flex flex-col gap-1 text-[12.5px] font-semibold">
            Batch
            <select value={draft.batch} onChange={(e) => setDraft({ ...draft, batch: e.target.value })} className={FIELD}>
              {BATCH_OPTIONS.map((b) => (
                <option key={b} value={b}>{b}</option>
              ))}
            </select>
          </label>

          <label className="flex flex-col gap-1 text-[12.5px] font-semibold">
            {action === 'egg_collection' ? 'Eggs collected' : 'Birds found dead'}
            <input
              type="number"
              inputMode="numeric"
              min={1}
              max={MAX_QUANTITY[action]}
              step={1}
              value={draft.quantity}
              onChange={(e) => setDraft({ ...draft, quantity: e.target.value })}
              aria-invalid={error !== null}
              aria-describedby={error ? 'quantity-error' : undefined}
              className={FIELD}
            />
            {error && (
              <span id="quantity-error" role="alert" className="text-[12px] font-semibold text-[#b4231f]">
                {error}
              </span>
            )}
          </label>

          <label className="flex flex-col gap-1 text-[12.5px] font-semibold">
            Note <span className="font-normal text-ink-muted">(optional)</span>
            <textarea
              rows={2}
              maxLength={200}
              value={draft.note}
              onChange={(e) => setDraft({ ...draft, note: e.target.value })}
              className="w-full rounded-[12px] border border-border bg-white p-3 text-base text-ink"
            />
          </label>

          <button type="submit" className="min-h-14 rounded-[14px] bg-gradient-to-br from-accent to-accent-2 px-4 text-[15px] font-extrabold text-white">
            Submit for approval
          </button>
        </form>
      ) : (
        <div className="mb-4 grid gap-3">
          {ACTIONS.map(({ type, title, hint, tone, Icon }) => (
            <button
              key={type}
              type="button"
              onClick={() => open(type)}
              className={`flex min-h-24 items-center gap-4 rounded-[22px] border border-white/60 bg-gradient-to-br p-4 text-left shadow-[0_1px_1px_rgba(23,21,34,0.03),0_10px_24px_-10px_rgba(23,21,34,0.18)] ${tone}`}
            >
              <span className="flex size-12 shrink-0 items-center justify-center rounded-[14px] bg-white/60">
                <Icon className="size-6" />
              </span>
              <span className="min-w-0">
                <span className="block text-[16px] font-extrabold">{title}</span>
                <span className="block text-[12.5px] text-ink-2">{hint}</span>
              </span>
            </button>
          ))}
        </div>
      )}

      <section aria-labelledby="my-entries">
        <h2 id="my-entries" className="mb-2 text-[14px] font-bold">My recent entries</h2>
        {mine.length === 0 ? (
          <p className="rounded-[16px] border border-border bg-surface p-4 text-[12.5px] text-ink-muted">You have not submitted anything yet.</p>
        ) : (
          <ul className="flex flex-col gap-2.5">
            {mine.map((entry) => (
              <li key={entry.id} className="rounded-[16px] border border-border bg-surface p-3.5">
                <div className="flex items-start justify-between gap-2">
                  <div className="min-w-0 text-[13px]">
                    <div className="font-bold">
                      {ENTRY_TYPE_LABEL[entry.type]} · {formatCount(entry.quantity)} {ENTRY_UNIT[entry.type]}
                    </div>
                    <div className="text-[11.5px] text-ink-muted">
                      <Truncate text={entry.batch} /> · {formatDateTime(entry.submittedAt)}
                    </div>
                  </div>
                  <EntryStatusBadge status={entry.status} />
                </div>
                {entry.status === 'rejected' && (
                  <div className="mt-2.5 rounded-[12px] bg-critical/5 p-2.5 text-[12.5px]">
                    <div className="font-bold text-[#b4231f]">Why it was rejected</div>
                    <p className="text-ink-2">{entry.rejectionReason ?? 'No reason was given.'}</p>
                    <button type="button" onClick={() => resubmit(entry)} className="mt-2 min-h-11 rounded-[10px] bg-accent px-4 text-[12.5px] font-bold text-white">
                      Fix and resubmit
                    </button>
                  </div>
                )}
              </li>
            ))}
          </ul>
        )}
      </section>
    </div>
  );
}
