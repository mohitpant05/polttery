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
import {
  getEggStock,
  issueFeed,
  listFacilities,
  listInventoryItems,
  listSuppliers,
  receiveGoods,
} from '../lib/api';
import type { Facility, InventoryItemInfo, SupplierInfo } from '../lib/api';
import { useAuth } from '../lib/auth';
import { serverMessage, useLoad } from '../lib/useLoad';
import { NoAccess } from './PlaceholderPage';

function ReceiveGoodsForm({ suppliers, facilities, items, onDone }: {
  suppliers: SupplierInfo[]; facilities: Facility[]; items: InventoryItemInfo[]; onDone: () => void;
}) {
  const { t } = useTranslation();
  const [supplierId, setSupplierId] = useState('');
  const [facilityId, setFacilityId] = useState('');
  const [itemId, setItemId] = useState(items[0]?.id ?? '');
  const [qty, setQty] = useState('');
  const [cost, setCost] = useState('');
  const [expiry, setExpiry] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault(); setErr('');
    if (!supplierId || !facilityId || !itemId || !qty) { setErr(t('feed.required')); return; }
    setBusy(true);
    try {
      await receiveGoods(supplierId, facilityId, [{ itemId, quantity: qty, unitCost: cost || '0', expiryDate: expiry || undefined }]);
      onDone();
    } catch (ex) { setErr(serverMessage(ex) ?? t('common.unreachable')); } finally { setBusy(false); }
  }

  return (
    <Card title={t('feed.receive.title')}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <SelectField label={t('feed.receive.supplier')} value={supplierId} onChange={(e) => setSupplierId(e.target.value)}>
          <option value="">{t('feed.receive.selectSupplier')}</option>
          {suppliers.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
        </SelectField>
        <SelectField label={t('feed.receive.facility')} value={facilityId} onChange={(e) => setFacilityId(e.target.value)}>
          <option value="">{t('feed.receive.selectFacility')}</option>
          {facilities.map((f) => <option key={f.id} value={f.id}>{f.name}</option>)}
        </SelectField>
        <SelectField label={t('feed.receive.item')} value={itemId} onChange={(e) => setItemId(e.target.value)}>
          {items.map((i) => <option key={i.id} value={i.id}>{i.name}</option>)}
        </SelectField>
        <TextField label={t('feed.receive.quantity')} type="number" min="1" value={qty} onChange={(e) => setQty(e.target.value)} />
        <TextField label={t('feed.receive.unitCost')} type="number" step="0.01" min="0" value={cost} onChange={(e) => setCost(e.target.value)} />
        <TextField label={t('feed.receive.expiry')} type="date" value={expiry} onChange={(e) => setExpiry(e.target.value)} />
        {err && <StatusMessage tone="error">{err}</StatusMessage>}
        <Button type="submit" disabled={busy}>{busy ? t('feed.receive.submitting') : t('feed.receive.submit')}</Button>
      </form>
    </Card>
  );
}

function IssueFeedForm({ facilities, items, onDone }: {
  facilities: Facility[]; items: InventoryItemInfo[]; onDone: () => void;
}) {
  const { t } = useTranslation();
  const [from, setFrom] = useState('');
  const [to, setTo] = useState('');
  const [itemId, setItemId] = useState(items[0]?.id ?? '');
  const [qty, setQty] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault(); setErr('');
    if (!from || !to || !itemId || !qty) { setErr(t('feed.required')); return; }
    setBusy(true);
    try { await issueFeed(from, to, '', itemId, qty); onDone(); }
    catch (ex) { setErr(serverMessage(ex) ?? t('common.unreachable')); } finally { setBusy(false); }
  }

  return (
    <Card title={t('feed.issue.title')}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <SelectField label={t('feed.issue.from')} value={from} onChange={(e) => setFrom(e.target.value)}>
          <option value="">{t('feed.receive.selectFacility')}</option>
          {facilities.map((f) => <option key={f.id} value={f.id}>{f.name}</option>)}
        </SelectField>
        <SelectField label={t('feed.issue.to')} value={to} onChange={(e) => setTo(e.target.value)}>
          <option value="">{t('feed.receive.selectFacility')}</option>
          {facilities.filter((f) => f.id !== from).map((f) => <option key={f.id} value={f.id}>{f.name}</option>)}
        </SelectField>
        <SelectField label={t('feed.issue.item')} value={itemId} onChange={(e) => setItemId(e.target.value)}>
          {items.map((i) => <option key={i.id} value={i.id}>{i.name}</option>)}
        </SelectField>
        <TextField label={t('feed.issue.quantity')} type="number" min="1" value={qty} onChange={(e) => setQty(e.target.value)} />
        {err && <StatusMessage tone="error">{err}</StatusMessage>}
        <Button type="submit" disabled={busy}>{busy ? t('feed.issue.submitting') : t('feed.issue.submit')}</Button>
      </form>
    </Card>
  );
}

function FeedContent({ canReceive, canIssue }: { canReceive: boolean; canIssue: boolean }) {
  const { t } = useTranslation();
  const [notice, setNotice] = useState('');
  const loadError = t('common.unreachable');
  const suppliers = useLoad(listSuppliers, loadError);
  const facilities = useLoad(listFacilities, loadError);
  const items = useLoad(() => listInventoryItems('feed'), loadError);
  const stock = useLoad(getEggStock, loadError); // reuses generic stock view
  const isLoading = suppliers.state.status === 'loading' || facilities.state.status === 'loading';
  const hasError = suppliers.state.status === 'error' || facilities.state.status === 'error' || items.state.status === 'error';
  const errorMessage = suppliers.state.status === 'error' ? suppliers.state.message
    : facilities.state.status === 'error' ? facilities.state.message
    : items.state.status === 'error' ? items.state.message
    : '';

  function refresh() { stock.reload(); }

  return (
    <div className="mx-auto max-w-3xl space-y-6 p-4 md:p-6">
      <PageHeader title={t('nav.feed')} subtitle={t('feed.subtitle')} />
      {notice && <StatusMessage tone="success">{notice}</StatusMessage>}
      {isLoading && (
        <>
          <Skeleton />
          <Skeleton />
        </>
      )}
      {hasError && !isLoading && (
        <InlineError
          title={t('feed.loadError')}
          message={errorMessage}
          onRetry={() => { suppliers.reload(); facilities.reload(); items.reload(); }}
        />
      )}
      {!isLoading && !hasError && (
        <>
          {canReceive && suppliers.state.status === 'ready' && facilities.state.status === 'ready' && items.state.status === 'ready' && (
            <ReceiveGoodsForm
              suppliers={suppliers.state.data} facilities={facilities.state.data} items={items.state.data}
              onDone={() => { setNotice(t('feed.receive.success')); refresh(); }}
            />
          )}
          {canIssue && facilities.state.status === 'ready' && items.state.status === 'ready' && (
            <IssueFeedForm
              facilities={facilities.state.data} items={items.state.data}
              onDone={() => { setNotice(t('feed.issue.success')); refresh(); }}
            />
          )}
        </>
      )}
    </div>
  );
}

export function FeedPage() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const has = (c: string) => state.user.permissions.includes(c);
  if (!has('feed.view')) return <NoAccess path="/feed" />;
  return <FeedContent canReceive={has('feed.receive')} canIssue={has('feed.issue')} />;
}
