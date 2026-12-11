import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Card } from '../components/Card';
import { PageHeader } from '../components/PageHeader';
import { Skeleton } from '../components/Skeleton';
import { Truncate } from '../components/Truncate';
import { ConnectError } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useLoad } from '../lib/useLoad';
import { NoAccess } from './PlaceholderPage';

const ACCT = 'farm.v1.AccountingService';

// Inline lightweight API calls to avoid bloating the shared api.ts for now
async function call<T>(method: string, body: object): Promise<T> {
  const headers: Record<string, string> = { 'Content-Type': 'application/json', 'Connect-Protocol-Version': '1' };
  const csrf = document.cookie.match(/(?:^|; )csrf_token=([^;]*)/)?.[1];
  if (csrf) headers['X-CSRF-Token'] = decodeURIComponent(csrf);
  const res = await fetch(`/api/${ACCT}/${method}`, { method: 'POST', credentials: 'include', headers, body: JSON.stringify(body) });
  const data = await res.json();
  if (!res.ok) throw new ConnectError(data.message ?? 'request failed', data.code ?? 'unknown');
  return data as T;
}

type Account = { id: string; code: string; name: string; accountType: string; isActive: boolean };
type JournalEntry = { id: string; entryDate: string; description: string; status: string; lines?: { accountName: string; debit: string; credit: string }[] };
type TrialBalanceRow = { accountCode: string; accountName: string; accountType: string; debit: string; credit: string };

function AccountingContent() {
  const { t } = useTranslation();
  const [tab, setTab] = useState<'coa' | 'journals' | 'trial'>('coa');
  const loadError = t('common.unreachable');

  const accounts = useLoad(() => call<{ accounts?: Account[] }>('ListAccounts', {}).then(r => r.accounts ?? []), loadError);
  const journals = useLoad(() => call<{ entries?: JournalEntry[] }>('ListJournalEntries', {}).then(r => r.entries ?? []), loadError);
  const trial = useLoad(() => call<{ rows?: TrialBalanceRow[] }>('GetTrialBalance', {}).then(r => r.rows ?? []), loadError);

  const isLoading = accounts.state.status === 'loading';

  const tabs = [
    { key: 'coa' as const, label: t('accounting.tabs.coa') },
    { key: 'journals' as const, label: t('accounting.tabs.journals') },
    { key: 'trial' as const, label: t('accounting.tabs.trial') },
  ];

  return (
    <div className="mx-auto max-w-4xl space-y-6 p-4 md:p-6">
      <PageHeader title={t('nav.accounting')} subtitle={t('accounting.subtitle')} />

      <div className="flex gap-2 border-b border-border pb-1">
        {tabs.map((tb) => (
          <button
            key={tb.key}
            className={`rounded-t px-3 py-1.5 text-[13px] ${tab === tb.key ? 'bg-surface font-medium text-ink' : 'text-ink-muted hover:text-ink'}`}
            onClick={() => setTab(tb.key)}
          >{tb.label}</button>
        ))}
      </div>

      {isLoading && (
        <>
          <Skeleton />
          <Skeleton />
        </>
      )}

      {tab === 'coa' && accounts.state.status === 'ready' && (
        <Card title={t('accounting.coa.title')}>
          {accounts.state.data.length === 0 ? (
            <p className="text-[12.5px] text-ink-muted">{t('accounting.coa.empty')}</p>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-[13px]">
                <thead><tr className="border-b border-border text-[11px] font-medium uppercase tracking-wider text-ink-muted">
                  <th className="pb-2 pr-4">{t('accounting.coa.code')}</th>
                  <th className="pb-2 pr-4">{t('accounting.coa.name')}</th>
                  <th className="pb-2">{t('accounting.coa.type')}</th>
                </tr></thead>
                <tbody>
                  {accounts.state.data.map((a) => (
                    <tr key={a.id} className="border-b border-border/50">
                      <td className="py-2 pr-4 font-mono text-[12px]">{a.code}</td>
                      <td className="py-2 pr-4"><Truncate text={a.name} max={30} /></td>
                      <td className="py-2 text-[12px]">{a.accountType}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </Card>
      )}

      {tab === 'journals' && journals.state.status === 'ready' && (
        <Card title={t('accounting.journals.title')}>
          {journals.state.data.length === 0 ? (
            <p className="text-[12.5px] text-ink-muted">{t('accounting.journals.empty')}</p>
          ) : (
            <div className="space-y-3">
              {journals.state.data.map((je) => (
                <div key={je.id} className="rounded-[12px] border border-border/50 p-3">
                  <div className="flex items-center justify-between">
                    <p className="text-[13px] font-medium">{je.description}</p>
                    <span className={`rounded px-2 py-0.5 text-[11px] ${je.status === 'posted' ? 'bg-green-50 text-green-700' : 'bg-yellow-50 text-yellow-700'}`}>
                      {je.status}
                    </span>
                  </div>
                  <p className="text-[11px] text-ink-muted">{je.entryDate}</p>
                  {je.lines && je.lines.length > 0 && (
                    <table className="mt-2 w-full text-[12px]">
                      <tbody>
                        {je.lines.map((l, i) => (
                          <tr key={i}>
                            <td className="py-0.5 pr-2">{l.accountName}</td>
                            <td className="py-0.5 pr-2 text-right font-mono">{l.debit !== '0' ? l.debit : ''}</td>
                            <td className="py-0.5 text-right font-mono">{l.credit !== '0' ? l.credit : ''}</td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  )}
                </div>
              ))}
            </div>
          )}
        </Card>
      )}

      {tab === 'trial' && trial.state.status === 'ready' && (
        <Card title={t('accounting.trial.title')}>
          {trial.state.data.length === 0 ? (
            <p className="text-[12.5px] text-ink-muted">{t('accounting.trial.empty')}</p>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-[13px]">
                <thead><tr className="border-b border-border text-[11px] font-medium uppercase tracking-wider text-ink-muted">
                  <th className="pb-2 pr-4">{t('accounting.coa.code')}</th>
                  <th className="pb-2 pr-4">{t('accounting.coa.name')}</th>
                  <th className="pb-2 pr-4 text-right">{t('accounting.trial.debit')}</th>
                  <th className="pb-2 text-right">{t('accounting.trial.credit')}</th>
                </tr></thead>
                <tbody>
                  {trial.state.data.map((r, i) => (
                    <tr key={i} className="border-b border-border/50">
                      <td className="py-2 pr-4 font-mono text-[12px]">{r.accountCode}</td>
                      <td className="py-2 pr-4">{r.accountName}</td>
                      <td className="py-2 pr-4 text-right font-mono">{r.debit !== '0' ? '₹' + r.debit : ''}</td>
                      <td className="py-2 text-right font-mono">{r.credit !== '0' ? '₹' + r.credit : ''}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </Card>
      )}
    </div>
  );
}

export function AccountingPage() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const has = (c: string) => state.user.permissions.includes(c);
  if (!has('accounting.view')) return <NoAccess path="/accounting" />;
  return <AccountingContent />;
}
