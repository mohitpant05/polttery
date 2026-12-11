import { useState } from 'react';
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
import { EntryStatusBadge } from '../components/EntryStatusBadge';
import {
  approveMortality,
  listBatches,
  listFacilities,
  listMortality,
  rejectMortality,
  submitMortality,
} from '../lib/api';
import type { BatchSummary, Facility, MortalityRecord } from '../lib/api';
import { useAuth } from '../lib/auth';
import { formatCount, formatDateTime } from '../lib/format';
import { serverMessage, useLoad } from '../lib/useLoad';
import { NoAccess } from './PlaceholderPage';

function MortalityRow({
  record,
  canApprove,
  onChanged,
}: {
  record: MortalityRecord;
  canApprove: boolean;
  onChanged: () => void;
}) {
  const { t } = useTranslation();
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState('');
  const [rejReason, setRejReason] = useState('');
  const [showReject, setShowReject] = useState(false);

  async function handleApprove() {
    setBusy(true); setErr('');
    try { await approveMortality(record.id); onChanged(); }
    catch (ex) { setErr(serverMessage(ex) ?? t('common.unreachable')); }
    finally { setBusy(false); }
  }
  async function handleReject() {
    setBusy(true); setErr('');
    try { await rejectMortality(record.id, rejReason); onChanged(); }
    catch (ex) { setErr(serverMessage(ex) ?? t('common.unreachable')); }
    finally { setBusy(false); }
  }

  const statusMap: Record<string, 'pending' | 'approved' | 'rejected'> = {
    submitted: 'pending', approved: 'approved', rejected: 'rejected',
  };

  return (
    <div className="rounded-[12px] border border-border bg-surface p-3">
      <div className="flex items-start justify-between gap-2">
        <div>
          <p className="text-[13px] font-medium">
            {formatCount(record.quantity)} {t('health.mortality.birds')} — <Truncate text={record.facilityName} />
            <span className="text-ink-muted"> ({record.batchCode})</span>
          </p>
          <p className="text-[11px] text-ink-muted">
            {t('health.mortality.submittedBy', { name: record.submittedByName })} · {formatDateTime(record.submittedAt)}
          </p>
          {record.cause && <p className="text-[11px] text-ink-muted">{t('health.mortality.cause')}: {record.cause}</p>}
          {record.reviewedByName && (
            <p className="text-[11px] text-ink-muted">
              {t('health.mortality.reviewedBy', { name: record.reviewedByName })}
              {record.reviewReason && ` — "${record.reviewReason}"`}
            </p>
          )}
        </div>
        <EntryStatusBadge status={statusMap[record.status] ?? 'pending'} />
      </div>
      {err && <StatusMessage tone="error">{err}</StatusMessage>}
      {canApprove && record.status === 'submitted' && (
        <div className="mt-2 flex gap-2">
          <Button onClick={handleApprove} disabled={busy}>{t('health.mortality.approve')}</Button>
          {!showReject ? (
            <Button variant="secondary" onClick={() => setShowReject(true)}>{t('health.mortality.reject')}</Button>
          ) : (
            <div className="flex gap-1">
              <input
                className="rounded border border-border px-2 py-1 text-[12px]"
                placeholder={t('health.mortality.rejectReason')}
                value={rejReason}
                onChange={(e) => setRejReason(e.target.value)}
              />
              <Button variant="secondary" onClick={handleReject} disabled={busy}>{t('health.mortality.confirmReject')}</Button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

function SubmitMortalityForm({
  facilities,
  batches,
  onDone,
}: {
  facilities: Facility[];
  batches: BatchSummary[];
  onDone: () => void;
}) {
  const { t } = useTranslation();
  const [facilityId, setFacilityId] = useState('');
  const [batchId, setBatchId] = useState('');
  const [qty, setQty] = useState('');
  const [cause, setCause] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault(); setErr('');
    if (!facilityId || !batchId || !qty || parseInt(qty, 10) <= 0) {
      setErr(t('health.mortality.invalidQuantity')); return;
    }
    setBusy(true);
    try { await submitMortality(batchId, facilityId, qty, cause); onDone(); }
    catch (ex) { setErr(serverMessage(ex) ?? t('common.unreachable')); }
    finally { setBusy(false); }
  }

  return (
    <Card title={t('health.mortality.submit')}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <SelectField label={t('health.mortality.facility')} value={facilityId} onChange={(e) => setFacilityId(e.target.value)}>
          <option value="">{t('health.mortality.selectFacility')}</option>
          {facilities.map((f) => <option key={f.id} value={f.id}>{f.name}</option>)}
        </SelectField>
        <SelectField label={t('health.mortality.batch')} value={batchId} onChange={(e) => setBatchId(e.target.value)}>
          <option value="">{t('health.mortality.selectBatch')}</option>
          {batches.filter((b) => b.status === 'active').map((b) => <option key={b.id} value={b.id}>{b.code}</option>)}
        </SelectField>
        <TextField label={t('health.mortality.quantity')} type="number" min="1" value={qty} onChange={(e) => setQty(e.target.value)} />
        <TextField label={t('health.mortality.cause')} value={cause} onChange={(e) => setCause(e.target.value)} />
        {err && <StatusMessage tone="error">{err}</StatusMessage>}
        <Button type="submit" disabled={busy}>{busy ? t('health.mortality.submitting') : t('health.mortality.submitBtn')}</Button>
      </form>
    </Card>
  );
}

function HealthContent({ canRecord, canApprove }: { canRecord: boolean; canApprove: boolean }) {
  const { t } = useTranslation();
  const [notice, setNotice] = useState('');
  const loadError = t('common.unreachable');
  const mortality = useLoad(listMortality, loadError);
  const facilities = useLoad(listFacilities, loadError);
  const batches = useLoad(listBatches, loadError);

  const isLoading = mortality.state.status === 'loading' || facilities.state.status === 'loading';
  const hasError = mortality.state.status === 'error' || facilities.state.status === 'error' || batches.state.status === 'error';
  const errorMessage = mortality.state.status === 'error' ? mortality.state.message
    : facilities.state.status === 'error' ? facilities.state.message
    : batches.state.status === 'error' ? batches.state.message
    : '';

  return (
    <div className="mx-auto max-w-3xl space-y-6 p-4 md:p-6">
      <PageHeader title={t('nav.health')} subtitle={t('health.subtitle')} />
      {notice && <StatusMessage tone="success">{notice}</StatusMessage>}
      {isLoading && (
        <>
          <Skeleton />
          <Skeleton />
        </>
      )}
      {hasError && !isLoading && (
        <InlineError
          title={t('health.loadError')}
          message={errorMessage}
          onRetry={() => { mortality.reload(); facilities.reload(); batches.reload(); }}
        />
      )}
      {!isLoading && !hasError && (
        <>
          {canRecord && facilities.state.status === 'ready' && batches.state.status === 'ready' && (
            <SubmitMortalityForm
              facilities={facilities.state.data}
              batches={batches.state.data}
              onDone={() => { setNotice(t('health.mortality.success')); mortality.reload(); }}
            />
          )}
          <section>
            <h2 className="mb-3 text-[15px] font-semibold">{t('health.mortality.title')}</h2>
            {mortality.state.status === 'ready' && mortality.state.data.length === 0 && (
              <p className="text-[12.5px] text-ink-muted">{t('health.mortality.empty')}</p>
            )}
            <div className="space-y-2">
              {mortality.state.status === 'ready' && mortality.state.data.map((r) => (
                <MortalityRow key={r.id} record={r} canApprove={canApprove} onChanged={() => { setNotice(t('health.mortality.reviewed')); mortality.reload(); }} />
              ))}
            </div>
          </section>
        </>
      )}
    </div>
  );
}

export function HealthPage() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const has = (c: string) => state.user.permissions.includes(c);
  if (!has('health.view') && !has('mortality.record')) return <NoAccess path="/health" />;
  return <HealthContent canRecord={has('mortality.record')} canApprove={has('mortality.approve')} />;
}
