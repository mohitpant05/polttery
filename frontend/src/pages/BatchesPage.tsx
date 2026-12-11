import { useState } from 'react';
import type { FormEvent } from 'react';
import { Trans, useTranslation } from 'react-i18next';
import { Button } from '../components/Button';
import { Card } from '../components/Card';
import { SelectField, TextField } from '../components/Field';
import { InlineError } from '../components/InlineError';
import { PageHeader } from '../components/PageHeader';
import { Skeleton } from '../components/Skeleton';
import { StatusMessage } from '../components/StatusMessage';
import { Truncate, truncateLabel } from '../components/Truncate';
import {
  BATCH_SOURCE_TYPES,
  closeBatch,
  createBatch,
  listBatches,
  listFacilities,
  listPendingTransfers,
  receiveBatchTransfer,
  requestBatchTransfer,
} from '../lib/api';
import type { BatchSourceType, BatchSummary, Facility, PendingTransfer } from '../lib/api';
import { useAuth } from '../lib/auth';
import { formatCount, formatDateTime, formatRelativeTime } from '../lib/format';
import { serverMessage, useLoad } from '../lib/useLoad';
import { NoAccess } from './PlaceholderPage';

// Locale keys are camelCase; the wire values are the backend enum.
const SOURCE_KEY = {
  external_supplier: 'batches.source.externalSupplier',
  own_rearing: 'batches.source.ownRearing',
} as const satisfies Record<BatchSourceType, string>;

const STATUS_KEY = {
  active: 'batches.status.active',
  closed: 'batches.status.closed',
} as const satisfies Record<BatchSummary['status'], string>;

// Whole, positive bird count. Kept as a string end to end: int64 values never
// pass through a float. The server enforces the upper bound and says so.
const QUANTITY_PATTERN = /^[1-9]\d{0,8}$/;

function isPositiveCount(raw: string): boolean {
  return QUANTITY_PATTERN.test(raw);
}

/** Display text for a count: plural form chosen from the number, digits come from the exact string. */
function useBirdsText() {
  const { t } = useTranslation();
  return (count: string) => t('common.birds', { count: Number(count), n: formatCount(count) });
}

function AddBatchForm({ facilities, onCreated }: { facilities: Facility[]; onCreated: (code: string) => void }) {
  const { t } = useTranslation();
  const [code, setCode] = useState('');
  const [sourceType, setSourceType] = useState<BatchSourceType>('external_supplier');
  const [facilityId, setFacilityId] = useState('');
  const [quantity, setQuantity] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function onSubmit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    const trimmed = code.trim();
    if (trimmed === '') return setError(t('batches.required', { field: t('batches.create.code') }));
    if (facilityId === '') return setError(t('batches.required', { field: t('batches.create.facility') }));
    if (!isPositiveCount(quantity.trim())) return setError(t('batches.invalidQuantity'));
    setBusy(true);
    setError(null);
    try {
      const batch = await createBatch(trimmed, sourceType, facilityId, quantity.trim());
      setCode('');
      setQuantity('');
      onCreated(batch.code);
    } catch (err) {
      setError(serverMessage(err) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  if (facilities.length === 0) {
    return <p className="text-[12.5px] text-ink-muted">{t('batches.create.noFacilities')}</p>;
  }

  return (
    <form onSubmit={(e) => void onSubmit(e)} noValidate className="grid gap-3 sm:grid-cols-2">
      <TextField label={t('batches.create.code')} value={code} onChange={(e) => setCode(e.target.value)} maxLength={64} required />
      <SelectField label={t('batches.create.source')} value={sourceType} onChange={(e) => setSourceType(e.target.value as BatchSourceType)}>
        {BATCH_SOURCE_TYPES.map((s) => (
          <option key={s} value={s}>
            {t(SOURCE_KEY[s])}
          </option>
        ))}
      </SelectField>
      <SelectField label={t('batches.create.facility')} value={facilityId} onChange={(e) => setFacilityId(e.target.value)} required>
        <option value="">{t('batches.create.facilityPlaceholder')}</option>
        {facilities.map((f) => (
          <option key={f.id} value={f.id}>
            {truncateLabel(f.name)}
          </option>
        ))}
      </SelectField>
      <TextField
        label={t('batches.create.quantity')}
        value={quantity}
        onChange={(e) => setQuantity(e.target.value)}
        inputMode="numeric"
        autoComplete="off"
        required
      />
      {error && (
        <div className="sm:col-span-2">
          <StatusMessage tone="error">{error}</StatusMessage>
        </div>
      )}
      <div className="sm:col-span-2">
        <Button type="submit" disabled={busy}>
          {busy ? t('batches.create.submitting') : t('batches.create.submit')}
        </Button>
      </div>
    </form>
  );
}

function TransferForm({
  batch,
  facilities,
  onRequested,
  onCancel,
}: {
  batch: BatchSummary;
  facilities: Facility[];
  onRequested: () => void;
  onCancel: () => void;
}) {
  const { t } = useTranslation();
  // Only facilities that actually hold live birds of this batch can send any.
  const sources = batch.byFacility.filter((f) => f.liveCount !== '0');
  const [fromId, setFromId] = useState(sources.length === 1 ? sources[0].facilityId : '');
  const [toId, setToId] = useState('');
  const [quantity, setQuantity] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const destinations = facilities.filter((f) => f.id !== fromId);

  if (sources.length === 0) {
    return <p className="mt-2 text-[12.5px] text-ink-muted">{t('batches.transfer.noSource')}</p>;
  }

  async function onSubmit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (fromId === '') return setError(t('batches.required', { field: t('batches.transfer.from') }));
    if (toId === '') return setError(t('batches.required', { field: t('batches.transfer.to') }));
    if (!isPositiveCount(quantity.trim())) return setError(t('batches.invalidQuantity'));
    setBusy(true);
    setError(null);
    try {
      await requestBatchTransfer(batch.id, fromId, toId, quantity.trim());
      onRequested();
    } catch (err) {
      setError(serverMessage(err) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form onSubmit={(e) => void onSubmit(e)} noValidate className="mt-3 grid gap-3 rounded-[14px] border border-border bg-page-2 p-3 sm:grid-cols-2">
      <SelectField
        label={t('batches.transfer.from')}
        value={fromId}
        onChange={(e) => {
          setFromId(e.target.value);
          if (e.target.value === toId) setToId('');
        }}
        required
      >
        <option value="">{t('batches.transfer.toPlaceholder')}</option>
        {sources.map((f) => (
          <option key={f.facilityId} value={f.facilityId}>
            {truncateLabel(f.facilityName)} ({t('batches.transfer.available', { n: formatCount(f.liveCount) })})
          </option>
        ))}
      </SelectField>
      <SelectField label={t('batches.transfer.to')} value={toId} onChange={(e) => setToId(e.target.value)} required>
        <option value="">{t('batches.transfer.toPlaceholder')}</option>
        {destinations.map((f) => (
          <option key={f.id} value={f.id}>
            {truncateLabel(f.name)}
          </option>
        ))}
      </SelectField>
      {destinations.length === 0 && (
        <p className="text-[12.5px] text-ink-muted sm:col-span-2">{t('batches.transfer.noDestination')}</p>
      )}
      <TextField
        label={t('batches.transfer.quantity')}
        value={quantity}
        onChange={(e) => setQuantity(e.target.value)}
        inputMode="numeric"
        autoComplete="off"
        required
      />
      {error && (
        <div className="sm:col-span-2">
          <StatusMessage tone="error">{error}</StatusMessage>
        </div>
      )}
      <div className="flex flex-wrap gap-2 sm:col-span-2">
        <Button type="submit" disabled={busy}>
          {busy ? t('batches.transfer.submitting') : t('batches.transfer.submit')}
        </Button>
        <Button variant="secondary" onClick={onCancel} disabled={busy}>
          {t('common.cancel')}
        </Button>
      </div>
    </form>
  );
}

function CloseControl({ batch, onClosed }: { batch: BatchSummary; onClosed: () => void }) {
  const { t } = useTranslation();
  const [confirming, setConfirming] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function close() {
    if (busy) return;
    setBusy(true);
    setError(null);
    try {
      await closeBatch(batch.id);
      onClosed();
    } catch (err) {
      // The server's message already names what is wrong (e.g. the remaining bird count).
      setError(serverMessage(err) ?? t('common.unreachable'));
      setConfirming(false);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="flex flex-col gap-2">
      {confirming ? (
        <div className="rounded-[12px] border border-critical/30 bg-critical/5 p-3">
          <p className="text-[12.5px] font-semibold">{t('batches.close.confirm', { code: truncateLabel(batch.code, 30) })}</p>
          <div className="mt-2 flex flex-wrap gap-2">
            <Button variant="danger" onClick={() => void close()} disabled={busy}>
              {busy ? t('batches.close.closing') : t('batches.close.confirmYes')}
            </Button>
            <Button variant="secondary" onClick={() => setConfirming(false)} disabled={busy}>
              {t('common.cancel')}
            </Button>
          </div>
        </div>
      ) : (
        <Button variant="secondary" onClick={() => setConfirming(true)}>
          {t('batches.close.open')}
        </Button>
      )}
      {error && <StatusMessage tone="error">{error}</StatusMessage>}
    </div>
  );
}

function BatchCard({
  batch,
  facilities,
  canTransfer,
  canClose,
  onChanged,
  onNotice,
}: {
  batch: BatchSummary;
  facilities: Facility[];
  canTransfer: boolean;
  canClose: boolean;
  onChanged: () => void;
  onNotice: (message: string) => void;
}) {
  const { t } = useTranslation();
  const birdsText = useBirdsText();
  const [transferOpen, setTransferOpen] = useState(false);
  const active = batch.status === 'active';

  return (
    <Card
      title={<Truncate text={batch.code} />}
      meta={t(STATUS_KEY[batch.status])}
      action={
        <div className="text-right">
          <div className="text-[10.5px] font-semibold uppercase tracking-wide text-ink-muted">{t('batches.totalLive')}</div>
          <div className="text-[18px] font-extrabold tabular-nums">{formatCount(batch.totalLiveCount)}</div>
        </div>
      }
    >
      <div className="mb-1 text-[11px] font-semibold uppercase tracking-wide text-ink-muted">{t('batches.byFacility')}</div>
      {batch.byFacility.length === 0 ? (
        <p className="text-[12.5px] text-ink-muted">{t('batches.noBirds')}</p>
      ) : (
        <ul className="flex flex-col gap-1.5">
          {batch.byFacility.map((f) => (
            <li key={f.facilityId} className="flex items-center justify-between gap-2 rounded-[12px] bg-page-2 px-3 py-2 text-[12.5px]">
              <Truncate text={f.facilityName} className="font-semibold" />
              <span className="shrink-0 tabular-nums">{birdsText(f.liveCount)}</span>
            </li>
          ))}
        </ul>
      )}

      {active && (canTransfer || canClose) && (
        <div className="mt-3 flex flex-col gap-2">
          <div className="flex flex-wrap gap-2">
            {canTransfer && !transferOpen && (
              <Button variant="secondary" onClick={() => setTransferOpen(true)}>
                {t('batches.transfer.open')}
              </Button>
            )}
          </div>
          {canTransfer && transferOpen && (
            <TransferForm
              batch={batch}
              facilities={facilities}
              onCancel={() => setTransferOpen(false)}
              onRequested={() => {
                setTransferOpen(false);
                onNotice(t('batches.transfer.success'));
                onChanged();
              }}
            />
          )}
          {canClose && (
            <CloseControl
              batch={batch}
              onClosed={() => {
                onNotice(t('batches.close.success', { code: truncateLabel(batch.code, 30) }));
                onChanged();
              }}
            />
          )}
        </div>
      )}
    </Card>
  );
}

function PendingTransferRow({ transfer, onReceived }: { transfer: PendingTransfer; onReceived: () => void }) {
  const { t, i18n } = useTranslation();
  const birdsText = useBirdsText();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function receive() {
    if (busy) return;
    setBusy(true);
    setError(null);
    try {
      await receiveBatchTransfer(transfer.id);
      onReceived();
    } catch (err) {
      setError(serverMessage(err) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <li className="rounded-[14px] border border-border bg-page-2 p-3">
      <div className="flex flex-wrap items-start justify-between gap-2">
        <div className="min-w-0 text-[12.5px]">
          <Truncate text={transfer.batchCode} className="block font-bold" />
          <div className="text-ink-2">
            <Trans
              i18nKey="batches.pending.summary"
              values={{ quantity: birdsText(transfer.quantity) }}
              components={{
                from: <Truncate text={transfer.fromFacilityName} className="font-semibold" />,
                to: <Truncate text={transfer.toFacilityName} className="font-semibold" />,
              }}
            />
          </div>
          <div className="mt-0.5 break-words text-[11.5px] text-ink-muted" title={formatDateTime(transfer.requestedAt)}>
            {t('batches.pending.requestedBy', {
              name: transfer.requestedByName,
              when: formatRelativeTime(transfer.requestedAt, i18n.language),
            })}
          </div>
        </div>
        <Button variant="success" onClick={() => void receive()} disabled={busy}>
          {busy ? t('batches.pending.receiving') : t('batches.pending.receive')}
        </Button>
      </div>
      {error && (
        <div className="mt-2">
          <StatusMessage tone="error">{error}</StatusMessage>
        </div>
      )}
    </li>
  );
}

function BatchesContent({
  canCreate,
  canTransfer,
  canClose,
  canViewFacilities,
}: {
  canCreate: boolean;
  canTransfer: boolean;
  canClose: boolean;
  canViewFacilities: boolean;
}) {
  const { t } = useTranslation();
  const [notice, setNotice] = useState<string | null>(null);
  const batches = useLoad(listBatches, t('common.unreachable'));
  // Destinations and placement targets come from the facilities the caller can see.
  const needsFacilities = canViewFacilities && (canCreate || canTransfer);
  const facilities = useLoad(listFacilities, t('common.unreachable'), needsFacilities);
  const pending = useLoad(listPendingTransfers, t('common.unreachable'), canTransfer);
  const facilityList = facilities.state.status === 'ready' ? facilities.state.data : [];

  function refresh() {
    batches.reload();
    if (canTransfer) pending.reload();
  }

  return (
    <div>
      <PageHeader title={t('nav.batches')} subtitle={t('batches.subtitle')} />

      {notice && (
        <div className="mb-3">
          <StatusMessage tone="success">{notice}</StatusMessage>
        </div>
      )}

      {canTransfer && (
        <div className="mb-3">
          <Card title={t('batches.pending.title')} meta={t('batches.pending.meta')}>
            {pending.state.status === 'loading' && <Skeleton className="h-16" />}
            {pending.state.status === 'error' && (
              <InlineError title={t('batches.pending.loadError')} message={pending.state.message} onRetry={pending.reload} />
            )}
            {pending.state.status === 'ready' &&
              (pending.state.data.length === 0 ? (
                <p className="text-[12.5px] text-ink-muted">{t('batches.pending.empty')}</p>
              ) : (
                <ul className="flex flex-col gap-2.5">
                  {pending.state.data.map((tr) => (
                    <PendingTransferRow
                      key={tr.id}
                      transfer={tr}
                      onReceived={() => {
                        setNotice(t('batches.pending.received'));
                        refresh();
                      }}
                    />
                  ))}
                </ul>
              ))}
          </Card>
        </div>
      )}

      {canCreate && (
        <div className="mb-3">
          <Card title={t('batches.create.title')}>
            {facilities.state.status === 'loading' && needsFacilities && <Skeleton className="h-16" />}
            {facilities.state.status === 'error' && needsFacilities && (
              <InlineError title={t('batches.loadError')} message={facilities.state.message} onRetry={facilities.reload} />
            )}
            {(!needsFacilities || facilities.state.status === 'ready') && (
              <AddBatchForm
                facilities={facilityList}
                onCreated={(code) => {
                  setNotice(t('batches.create.success', { code: truncateLabel(code, 30) }));
                  refresh();
                }}
              />
            )}
          </Card>
        </div>
      )}

      {batches.state.status === 'error' && (
        <InlineError title={t('batches.loadError')} message={batches.state.message} onRetry={batches.reload} />
      )}

      <section aria-busy={batches.state.status === 'loading'} aria-label={t('nav.batches')} className="flex flex-col gap-3">
        {batches.state.status === 'loading' && (
          <>
            <Skeleton className="h-32" />
            <Skeleton className="h-32" />
          </>
        )}
        {batches.state.status === 'ready' && batches.state.data.length === 0 && (
          <p className="rounded-[16px] border border-border bg-surface p-4 text-[12.5px] text-ink-muted">{t('batches.empty')}</p>
        )}
        {batches.state.status === 'ready' &&
          batches.state.data.map((batch) => (
            <BatchCard
              key={batch.id}
              batch={batch}
              facilities={facilityList}
              canTransfer={canTransfer}
              canClose={canClose}
              onChanged={refresh}
              onNotice={setNotice}
            />
          ))}
      </section>
    </div>
  );
}

export function BatchesPage() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const has = (code: string) => state.user.permissions.includes(code);
  if (!has('batches.view')) return <NoAccess path="/batches" />;

  return (
    <BatchesContent
      canCreate={has('batches.create')}
      canTransfer={has('batches.transfer')}
      canClose={has('batches.close')}
      canViewFacilities={has('facilities.view')}
    />
  );
}
