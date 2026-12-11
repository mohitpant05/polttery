import { useEffect, useState } from 'react';
import type { FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Button } from '../components/Button';
import { Card } from '../components/Card';
import { SelectField, TextField } from '../components/Field';
import { InlineError } from '../components/InlineError';
import { PageHeader } from '../components/PageHeader';
import { Skeleton } from '../components/Skeleton';
import { StatusMessage } from '../components/StatusMessage';
import { Truncate } from '../components/Truncate';
import {
  collectEggs,
  getEggStock,
  listBatches,
  listEggCollections,
  listEggGrades,
  listEggSales,
  listFacilities,
  listPendingEggTransfers,
  receiveEggTransfer,
  requestEggTransfer,
  sellEggs,
} from '../lib/api';
import type {
  BatchSummary,
  EggCollectionSession,
  EggGrade,
  EggSale,
  EggStockEntry,
  PendingEggTransfer,
} from '../lib/api';
import { useAuth } from '../lib/auth';
import { formatCount, formatDateTime, formatRelativeTime } from '../lib/format';
import { serverMessage, useLoad } from '../lib/useLoad';
import { NoAccess } from './PlaceholderPage';

// The three forms below only ever read `id`/`name` off a facility -- this
// lets a collect-only user (no facilities.view) populate them from their own
// assignedFacilities (lib/auth.tsx) instead of the full ListFacilities call.
type FacilityOption = { id: string; name: string };

/* -------------------------------------------------------------------------- */
/*  Egg stock table                                                           */
/* -------------------------------------------------------------------------- */

function StockTable({ entries }: { entries: EggStockEntry[] }) {
  const { t } = useTranslation();
  if (entries.length === 0) {
    return <p className="text-[12.5px] text-ink-muted">{t('eggs.stock.empty')}</p>;
  }
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-left text-[13px]">
        <thead>
          <tr className="border-b border-border text-[11px] font-medium uppercase tracking-wider text-ink-muted">
            <th className="pb-2 pr-4">{t('eggs.stock.grade')}</th>
            <th className="pb-2 pr-4">{t('eggs.stock.facility')}</th>
            <th className="pb-2 text-right">{t('eggs.stock.quantity')}</th>
          </tr>
        </thead>
        <tbody>
          {entries.map((e, i) => (
            <tr key={i} className="border-b border-border/50">
              <td className="py-2 pr-4"><Truncate text={e.gradeName} /></td>
              <td className="py-2 pr-4"><Truncate text={e.facilityName} /></td>
              <td className="py-2 text-right font-mono">{formatCount(e.quantity)}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

/* -------------------------------------------------------------------------- */
/*  Collect eggs form                                                         */
/* -------------------------------------------------------------------------- */

function CollectForm({
  facilities,
  batches,
  grades,
  onDone,
}: {
  facilities: FacilityOption[];
  batches: BatchSummary[];
  grades: EggGrade[];
  onDone: () => void;
}) {
  const { t } = useTranslation();
  const [facilityId, setFacilityId] = useState('');
  const [batchId, setBatchId] = useState('');
  const [lines, setLines] = useState([{ gradeId: grades[0]?.id ?? '', quantity: '' }]);
  const [rejQty, setRejQty] = useState('');
  const [rejReason, setRejReason] = useState('damaged');
  const [notes, setNotes] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);

  const activeBatches = batches.filter((b) => b.status === 'active');

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setErr('');
    if (!facilityId) { setErr(t('eggs.required', { field: t('eggs.collect.facility') })); return; }
    if (!batchId) { setErr(t('eggs.required', { field: t('eggs.collect.batch') })); return; }
    const validLines = lines.filter((l) => l.gradeId && l.quantity && parseInt(l.quantity, 10) > 0);
    if (validLines.length === 0) { setErr(t('eggs.invalidQuantity')); return; }

    setBusy(true);
    try {
      const rejections =
        rejQty && parseInt(rejQty, 10) > 0
          ? [{ quantity: rejQty, reason: rejReason || 'damaged' }]
          : [];
      await collectEggs(
        facilityId,
        batchId,
        validLines.map((l) => ({ gradeId: l.gradeId, quantity: l.quantity })),
        rejections,
        notes,
        crypto.randomUUID(),
      );
      onDone();
    } catch (ex) {
      setErr(serverMessage(ex) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <Card title={t('eggs.collect.title')}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <SelectField
          label={t('eggs.collect.facility')}
          value={facilityId}
          onChange={(e) => setFacilityId(e.target.value)}
        >
          <option value="">{t('eggs.collect.facilityPlaceholder')}</option>
          {facilities.map((f) => (
            <option key={f.id} value={f.id}>{f.name}</option>
          ))}
        </SelectField>

        <SelectField
          label={t('eggs.collect.batch')}
          value={batchId}
          onChange={(e) => setBatchId(e.target.value)}
        >
          <option value="">{t('eggs.collect.batchPlaceholder')}</option>
          {activeBatches.map((b) => (
            <option key={b.id} value={b.id}>{b.code}</option>
          ))}
        </SelectField>

        {lines.map((line, i) => (
          <div key={i} className="flex gap-2">
            <SelectField
              label={i === 0 ? t('eggs.collect.grade') : ''}
              value={line.gradeId}
              onChange={(e) => {
                const next = [...lines];
                next[i] = { ...next[i], gradeId: e.target.value };
                setLines(next);
              }}
              className="flex-1"
            >
              {grades.map((g) => (
                <option key={g.id} value={g.id}>{g.name}</option>
              ))}
            </SelectField>
            <TextField
              label={i === 0 ? t('eggs.collect.quantity') : ''}
              type="number"
              min="1"
              value={line.quantity}
              onChange={(e) => {
                const next = [...lines];
                next[i] = { ...next[i], quantity: e.target.value };
                setLines(next);
              }}
              className="w-28"
            />
          </div>
        ))}
        <button
          type="button"
          className="text-[12px] text-primary hover:underline"
          onClick={() => setLines([...lines, { gradeId: grades[0]?.id ?? '', quantity: '' }])}
        >
          + {t('eggs.collect.addLine')}
        </button>

        <div className="flex gap-2">
          <TextField
            label={t('eggs.collect.rejectedQuantity')}
            type="number"
            min="0"
            value={rejQty}
            onChange={(e) => setRejQty(e.target.value)}
            className="w-28"
          />
          <TextField
            label={t('eggs.collect.rejectedReason')}
            value={rejReason}
            onChange={(e) => setRejReason(e.target.value)}
            className="flex-1"
          />
        </div>

        <TextField
          label={t('eggs.collect.notes')}
          value={notes}
          onChange={(e) => setNotes(e.target.value)}
        />

        {err && <StatusMessage tone="error">{err}</StatusMessage>}
        <Button type="submit" disabled={busy}>
          {busy ? t('eggs.collect.submitting') : t('eggs.collect.submit')}
        </Button>
      </form>
    </Card>
  );
}

/* -------------------------------------------------------------------------- */
/*  Transfer form                                                             */
/* -------------------------------------------------------------------------- */

function TransferForm({
  facilities,
  grades,
  stock,
  onDone,
}: {
  facilities: FacilityOption[];
  grades: EggGrade[];
  stock: EggStockEntry[];
  onDone: () => void;
}) {
  const { t } = useTranslation();
  const [from, setFrom] = useState('');
  const [to, setTo] = useState('');
  const [gradeId, setGradeId] = useState(grades[0]?.id ?? '');
  const [qty, setQty] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);

  const available = stock
    .filter((s) => s.facilityId === from && s.gradeId === gradeId)
    .reduce((sum, s) => sum + parseInt(s.quantity, 10), 0);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setErr('');
    if (!from || !to || !gradeId || !qty || parseInt(qty, 10) <= 0) {
      setErr(t('eggs.invalidQuantity'));
      return;
    }
    setBusy(true);
    try {
      await requestEggTransfer(from, to, gradeId, qty);
      onDone();
    } catch (ex) {
      setErr(serverMessage(ex) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <Card title={t('eggs.transfer.request')}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <SelectField label={t('eggs.transfer.from')} value={from} onChange={(e) => setFrom(e.target.value)}>
          <option value="">{t('eggs.collect.facilityPlaceholder')}</option>
          {facilities.map((f) => <option key={f.id} value={f.id}>{f.name}</option>)}
        </SelectField>
        <SelectField label={t('eggs.transfer.to')} value={to} onChange={(e) => setTo(e.target.value)}>
          <option value="">{t('eggs.transfer.toPlaceholder')}</option>
          {facilities.filter((f) => f.id !== from).map((f) => <option key={f.id} value={f.id}>{f.name}</option>)}
        </SelectField>
        <SelectField label={t('eggs.transfer.grade')} value={gradeId} onChange={(e) => setGradeId(e.target.value)}>
          {grades.map((g) => <option key={g.id} value={g.id}>{g.name}</option>)}
        </SelectField>
        {from && gradeId && <p className="text-[11px] text-ink-muted">{formatCount(String(available))} {t('eggs.stock.title').toLowerCase()}</p>}
        <TextField label={t('eggs.transfer.quantity')} type="number" min="1" value={qty} onChange={(e) => setQty(e.target.value)} />
        {err && <StatusMessage tone="error">{err}</StatusMessage>}
        <Button type="submit" disabled={busy}>
          {busy ? t('eggs.transfer.submitting') : t('eggs.transfer.submit')}
        </Button>
      </form>
    </Card>
  );
}

/* -------------------------------------------------------------------------- */
/*  Pending egg transfers                                                     */
/* -------------------------------------------------------------------------- */

function PendingEggTransferRow({ transfer, onReceived }: { transfer: PendingEggTransfer; onReceived: () => void }) {
  const { t, i18n } = useTranslation();
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState('');

  async function handleReceive() {
    setBusy(true);
    setErr('');
    try {
      await receiveEggTransfer(transfer.id);
      onReceived();
    } catch (ex) {
      setErr(serverMessage(ex) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="rounded-[12px] border border-border bg-surface p-3">
      <p className="text-[13px]">
        {formatCount(String(transfer.quantity))} {transfer.gradeName}{' '}
        <Truncate text={transfer.fromFacilityName} /> → <Truncate text={transfer.toFacilityName} />
      </p>
      <p className="text-[11px] text-ink-muted">
        {t('eggs.pending.requestedBy', {
          name: transfer.requestedByName,
          when: formatRelativeTime(transfer.requestedAt, i18n.language),
        })}
      </p>
      {err && <StatusMessage tone="error">{err}</StatusMessage>}
      <Button className="mt-2" onClick={handleReceive} disabled={busy}>
        {busy ? t('eggs.pending.receiving') : t('eggs.pending.receive')}
      </Button>
    </div>
  );
}

/* -------------------------------------------------------------------------- */
/*  Sale form                                                                 */
/* -------------------------------------------------------------------------- */

function SaleForm({
  facilities,
  grades,
  onDone,
}: {
  facilities: FacilityOption[];
  grades: EggGrade[];
  onDone: () => void;
}) {
  const { t } = useTranslation();
  const [facilityId, setFacilityId] = useState('');
  const [gradeId, setGradeId] = useState(grades[0]?.id ?? '');
  const [qty, setQty] = useState('');
  const [price, setPrice] = useState('');
  const [customer, setCustomer] = useState('');
  const [notes, setNotes] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setErr('');
    if (!facilityId || !gradeId || !qty || parseInt(qty, 10) <= 0) {
      setErr(t('eggs.invalidQuantity'));
      return;
    }
    setBusy(true);
    try {
      await sellEggs(
        facilityId,
        [{ gradeId, quantity: qty, unitPrice: price || '0' }],
        customer,
        notes,
        crypto.randomUUID(),
      );
      onDone();
    } catch (ex) {
      setErr(serverMessage(ex) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <Card title={t('eggs.sales.sell')}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <SelectField label={t('eggs.sales.facility')} value={facilityId} onChange={(e) => setFacilityId(e.target.value)}>
          <option value="">{t('eggs.collect.facilityPlaceholder')}</option>
          {facilities.map((f) => <option key={f.id} value={f.id}>{f.name}</option>)}
        </SelectField>
        <SelectField label={t('eggs.sales.grade')} value={gradeId} onChange={(e) => setGradeId(e.target.value)}>
          {grades.map((g) => <option key={g.id} value={g.id}>{g.name}</option>)}
        </SelectField>
        <TextField label={t('eggs.sales.quantity')} type="number" min="1" value={qty} onChange={(e) => setQty(e.target.value)} />
        <TextField label={t('eggs.sales.unitPrice')} type="number" step="0.01" min="0" value={price} onChange={(e) => setPrice(e.target.value)} />
        <TextField label={t('eggs.sales.customer')} value={customer} onChange={(e) => setCustomer(e.target.value)} />
        <TextField label={t('eggs.sales.notes')} value={notes} onChange={(e) => setNotes(e.target.value)} />
        {err && <StatusMessage tone="error">{err}</StatusMessage>}
        <Button type="submit" disabled={busy}>
          {busy ? t('eggs.sales.submitting') : t('eggs.sales.submit')}
        </Button>
      </form>
    </Card>
  );
}

/* -------------------------------------------------------------------------- */
/*  Recent collections list                                                   */
/* -------------------------------------------------------------------------- */

function CollectionsList({ sessions }: { sessions: EggCollectionSession[] }) {
  const { t } = useTranslation();
  if (sessions.length === 0) {
    return <p className="text-[12.5px] text-ink-muted">{t('eggs.collections.empty')}</p>;
  }
  return (
    <div className="space-y-2">
      {sessions.slice(0, 20).map((s) => (
        <div key={s.id} className="rounded-[12px] border border-border/50 bg-surface p-3">
          <p className="text-[13px] font-medium">
            {t('eggs.collections.session', { facility: s.facilityName })}
            {' '}<span className="text-ink-muted">({s.batchCode})</span>
          </p>
          <p className="text-[11px] text-ink-muted">
            {formatDateTime(s.collectedAt)} · {t('eggs.collections.by', { name: s.collectedByName })}
          </p>
          <div className="mt-1 flex flex-wrap gap-2">
            {s.lines.map((l, i) => (
              <span key={i} className="rounded bg-surface-raised px-2 py-0.5 text-[11px]">
                {l.gradeName}: {formatCount(String(l.quantity))}
              </span>
            ))}
            {s.rejections.map((r, i) => (
              <span key={`r-${i}`} className="rounded bg-red-50 px-2 py-0.5 text-[11px] text-red-700">
                {t('eggs.collect.rejected')}: {formatCount(String(r.quantity))} ({r.reason})
              </span>
            ))}
          </div>
          {s.notes && <p className="mt-1 text-[11px] text-ink-muted">{s.notes}</p>}
        </div>
      ))}
    </div>
  );
}

/* -------------------------------------------------------------------------- */
/*  Sales list                                                                */
/* -------------------------------------------------------------------------- */

function SalesList({ sales }: { sales: EggSale[] }) {
  const { t } = useTranslation();
  if (sales.length === 0) {
    return <p className="text-[12.5px] text-ink-muted">{t('eggs.sales.empty')}</p>;
  }
  return (
    <div className="space-y-2">
      {sales.slice(0, 20).map((s) => (
        <div key={s.id} className="rounded-[12px] border border-border/50 bg-surface p-3">
          <p className="text-[13px] font-medium">
            <Truncate text={s.facilityName} />
            {s.customerName && <span className="text-ink-muted"> → {s.customerName}</span>}
          </p>
          <p className="text-[11px] text-ink-muted">
            {formatDateTime(s.soldAt)} · {s.soldByName}
          </p>
          <div className="mt-1 flex flex-wrap gap-2">
            {s.lines.map((l, i) => (
              <span key={i} className="rounded bg-surface-raised px-2 py-0.5 text-[11px]">
                {l.gradeName}: {formatCount(String(l.quantity))} × ₹{l.unitPrice}
              </span>
            ))}
          </div>
          {s.notes && <p className="mt-1 text-[11px] text-ink-muted">{s.notes}</p>}
        </div>
      ))}
    </div>
  );
}

/* -------------------------------------------------------------------------- */
/*  Main eggs content                                                         */
/* -------------------------------------------------------------------------- */

function EggsContent({
  canViewEggs,
  canViewFacilities,
  canCollect,
  canTransfer,
  canSell,
  assignedFacilities,
}: {
  canViewEggs: boolean;
  canViewFacilities: boolean;
  canCollect: boolean;
  canTransfer: boolean;
  canSell: boolean;
  assignedFacilities: { facilityId: string; facilityName: string }[];
}) {
  const { t } = useTranslation();
  const [notice, setNotice] = useState('');
  const loadError = t('eggs.loadError');

  // Each of these is only fetched when the signed-in user actually holds the
  // permission the backend requires for it, so a collect-only worker never
  // blocks on (or gets denied by) data they were never going to see anyway --
  // see batches.ListBatches / eggs.ListEggGrades for the matching backend
  // side of this (both also accept eggs.collect, not just the *.view perm).
  const grades = useLoad(listEggGrades, loadError);
  const batches = useLoad(listBatches, loadError);
  const stock = useLoad(getEggStock, loadError, canViewEggs);
  const collections = useLoad(listEggCollections, loadError, canViewEggs);
  const sales = useLoad(listEggSales, loadError, canViewEggs);
  const pending = useLoad(listPendingEggTransfers, loadError, canTransfer);
  const facilities = useLoad(listFacilities, loadError, canViewFacilities);

  // Collect/Transfer/Sell forms all need a facility picker. Use the real
  // list when the user can view it; otherwise fall back to their own
  // assignment (identity information, not gated by facilities.view --
  // see AssignedFacility in lib/api.ts) so they still see their own shed.
  const facilityOptions: FacilityOption[] =
    canViewFacilities && facilities.state.status === 'ready'
      ? facilities.state.data.map((f) => ({ id: f.id, name: f.name }))
      : assignedFacilities.map((f) => ({ id: f.facilityId, name: f.facilityName }));

  function refresh() {
    if (canViewEggs) {
      stock.reload();
      collections.reload();
      sales.reload();
    }
    if (canTransfer) pending.reload();
  }

  function retryAll() {
    grades.reload();
    batches.reload();
    if (canViewEggs) stock.reload();
    if (canViewFacilities) facilities.reload();
  }

  // The banner has no dismiss affordance of its own (StatusMessage is a
  // plain announced line, by design) -- clear it after a few seconds instead.
  useEffect(() => {
    if (!notice) return;
    const id = setTimeout(() => setNotice(''), 4000);
    return () => clearTimeout(id);
  }, [notice]);

  const isLoading =
    grades.state.status === 'loading' ||
    batches.state.status === 'loading' ||
    (canViewEggs && stock.state.status === 'loading') ||
    (canViewFacilities && facilities.state.status === 'loading');

  const hasError =
    grades.state.status === 'error' ||
    batches.state.status === 'error' ||
    (canViewEggs && stock.state.status === 'error') ||
    (canViewFacilities && facilities.state.status === 'error');

  const errorMessage =
    (grades.state.status === 'error' && grades.state.message) ||
    (batches.state.status === 'error' && batches.state.message) ||
    (canViewEggs && stock.state.status === 'error' && stock.state.message) ||
    (canViewFacilities && facilities.state.status === 'error' && facilities.state.message) ||
    loadError;

  return (
    <div className="mx-auto max-w-3xl space-y-6 p-4 md:p-6">
      <PageHeader title={t('nav.eggs')} subtitle={t('eggs.subtitle')} />

      {notice && <StatusMessage tone="success">{notice}</StatusMessage>}

      {isLoading && (
        <div className="space-y-2">
          {Array.from({ length: 4 }, (_, i) => <Skeleton key={i} />)}
        </div>
      )}
      {hasError && <InlineError title={t('eggs.loadError')} message={errorMessage} onRetry={retryAll} />}

      {!isLoading && !hasError && (
        <>
          {/* Egg stock table -- requires eggs.view, so a collect-only worker
              does not see this section at all (they don't need it to submit
              a collection, and GetEggStock would deny them anyway). */}
          {canViewEggs && (
            <section>
              <Card title={t('eggs.stock.title')}>
                <StockTable entries={stock.state.status === 'ready' ? stock.state.data : []} />
              </Card>
            </section>
          )}

          {/* Collection form */}
          {canCollect && grades.state.status === 'ready' && grades.state.data.length > 0 &&
            batches.state.status === 'ready' && (
            <CollectForm
              facilities={facilityOptions}
              batches={batches.state.data}
              grades={grades.state.data}
              onDone={() => {
                setNotice(t('eggs.collect.success'));
                refresh();
              }}
            />
          )}

          {/* Transfer form */}
          {canTransfer && grades.state.status === 'ready' && grades.state.data.length > 0 &&
            canViewEggs && stock.state.status === 'ready' && (
            <TransferForm
              facilities={facilityOptions}
              grades={grades.state.data}
              stock={stock.state.data}
              onDone={() => {
                setNotice(t('eggs.transfer.success'));
                refresh();
              }}
            />
          )}

          {/* Pending transfers */}
          {canTransfer && pending.state.status === 'ready' && pending.state.data.length > 0 && (
            <section>
              <h2 className="mb-3 text-[15px] font-semibold">{t('eggs.pending.title')}</h2>
              <div className="space-y-2">
                {pending.state.data.map((pt) => (
                  <PendingEggTransferRow
                    key={pt.id}
                    transfer={pt}
                    onReceived={() => {
                      setNotice(t('eggs.pending.received'));
                      refresh();
                    }}
                  />
                ))}
              </div>
            </section>
          )}

          {/* Sale form */}
          {canSell && grades.state.status === 'ready' && grades.state.data.length > 0 && (
            <SaleForm
              facilities={facilityOptions}
              grades={grades.state.data}
              onDone={() => {
                setNotice(t('eggs.sales.success'));
                refresh();
              }}
            />
          )}

          {/* Recent collections / sales -- both backed by eggs.view RPCs. */}
          {canViewEggs && (
            <>
              <section>
                <h2 className="mb-3 text-[15px] font-semibold">{t('eggs.collections.title')}</h2>
                <CollectionsList sessions={collections.state.status === 'ready' ? collections.state.data : []} />
              </section>
              <section>
                <h2 className="mb-3 text-[15px] font-semibold">{t('eggs.sales.title')}</h2>
                <SalesList sales={sales.state.status === 'ready' ? sales.state.data : []} />
              </section>
            </>
          )}
        </>
      )}
    </div>
  );
}

/* -------------------------------------------------------------------------- */
/*  Page wrapper with permission gate                                         */
/* -------------------------------------------------------------------------- */

export function EggsPage() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const has = (code: string) => state.user.permissions.includes(code);
  if (!has('eggs.view') && !has('eggs.collect')) return <NoAccess path="/eggs" />;

  return (
    <EggsContent
      canViewEggs={has('eggs.view')}
      canViewFacilities={has('facilities.view')}
      canCollect={has('eggs.collect')}
      canTransfer={has('eggs.transfer')}
      canSell={has('eggs.sell')}
      assignedFacilities={state.user.assignedFacilities}
    />
  );
}
