import { useEffect, useState } from 'react';
import { Card } from '../components/Card';
import { GroupedBarChart } from '../components/charts/GroupedBarChart';
import { LineChart } from '../components/charts/LineChart';
import { RankBar } from '../components/charts/RankBar';
import { Sparkline } from '../components/charts/Sparkline';
import { ApprovalQueue } from '../components/ApprovalQueue';
import { BatchesIcon, EggsIcon, FeedIcon, HealthIcon, AccountingIcon, ReportsIcon, BellIcon } from '../components/icons';
import { KpiTile } from '../components/KpiTile';
import { PageHeader } from '../components/PageHeader';
import { ConnectError, getOwnerSummary } from '../lib/api';
import type { GetOwnerSummaryResponse } from '../lib/api';
import {
  AR_AP,
  DEMO_FARMS,
  EGG_RECON_6,
  EGG_REVENUE_6_LAKH,
  FEED_COST_6_LAKH,
  MONTHS_12,
  MONTHS_6,
  REVENUE_12_LAKH,
} from '../lib/demoData';
import { useDemoStore } from '../lib/demoStore';
import { formatCount, formatInrCompact, formatLongDate, formatPct } from '../lib/format';

type SummaryState =
  | { status: 'loading' }
  | { status: 'error'; message: string }
  | { status: 'ready'; data: GetOwnerSummaryResponse };

const ICON = 'size-4';

function errorMessage(err: unknown): string {
  if (err instanceof ConnectError) return err.message;
  return 'The server could not be reached.';
}

function ProgressRow({ label, value, caption, pct }: { label: string; value: string; caption: string; pct: number }) {
  return (
    <div>
      <div className="mb-1 flex items-baseline justify-between gap-2 text-[12.5px]">
        <span className="font-semibold">{label}</span>
        <span className="font-extrabold tabular-nums">{value}</span>
      </div>
      <div
        role="progressbar"
        aria-label={`${label}: ${pct}% ${caption}`}
        aria-valuemin={0}
        aria-valuemax={100}
        aria-valuenow={pct}
        className="h-2.5 overflow-hidden rounded-full bg-page-2"
      >
        <div className="h-full rounded-full bg-accent" style={{ width: `${pct}%` }} />
      </div>
      <div className="mt-1 text-[11.3px] text-ink-muted">
        {pct}% {caption}
      </div>
    </div>
  );
}

function TileSkeleton() {
  return <div aria-hidden="true" className="h-[108px] rounded-[22px] border border-border bg-page-2" />;
}

export function OwnerDashboard() {
  const { entries } = useDemoStore();
  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const [summary, setSummary] = useState<SummaryState>({ status: 'loading' });
  const [reloadKey, setReloadKey] = useState(0);

  useEffect(() => {
    let cancelled = false;
    getOwnerSummary('demo-tenant')
      .then((data) => {
        if (!cancelled) setSummary({ status: 'ready', data });
      })
      .catch((err: unknown) => {
        if (!cancelled) setSummary({ status: 'error', message: errorMessage(err) });
      });
    return () => {
      cancelled = true;
    };
  }, [reloadKey]);

  function retry() {
    setSummary({ status: 'loading' });
    setReloadKey((k) => k + 1);
  }

  const pendingTile = (
    <KpiTile
      label="Pending Approvals"
      value={String(pendingCount)}
      delta="Live — this demo session"
      tone="lav"
      icon={<BellIcon className={ICON} />}
    />
  );

  return (
    <div>
      <PageHeader title="Business overview" subtitle={`${formatLongDate()} · Sundar Poultry Group`} />

      {summary.status === 'error' && (
        <div role="alert" className="mb-3 flex flex-wrap items-center justify-between gap-2 rounded-[16px] border border-critical/30 bg-critical/5 p-3.5 text-[12.5px]">
          <div>
            <div className="font-bold text-[#b4231f]">Business metrics could not be loaded</div>
            <div className="text-ink-2">{summary.message}</div>
          </div>
          <button type="button" onClick={retry} className="min-h-10 rounded-[10px] bg-accent px-4 text-[12.5px] font-bold text-white">
            Retry
          </button>
        </div>
      )}

      <section aria-label="Key metrics" aria-busy={summary.status === 'loading'} className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        {summary.status === 'loading' && Array.from({ length: 7 }, (_, i) => <TileSkeleton key={i} />)}
        {summary.status === 'ready' && (
          <>
            <KpiTile label="Live Bird Count" value={formatCount(summary.data.liveBirdCount)} tone="mint" icon={<BatchesIcon className={ICON} />} />
            <KpiTile label="Hen-Day Production" value={formatPct(summary.data.henDayProductionPct)} tone="lav" icon={<EggsIcon className={ICON} />} />
            <KpiTile label="Eggs Collected MTD" value={formatCount(summary.data.eggsCollectedMtd)} tone="peach" icon={<EggsIcon className={ICON} />} />
            <KpiTile label="Egg Revenue MTD" value={formatInrCompact(summary.data.eggRevenueMtd)} tone="blush" icon={<AccountingIcon className={ICON} />} />
            <KpiTile label="Feed Cost MTD" value={formatInrCompact(summary.data.feedCostMtd)} tone="peach" icon={<FeedIcon className={ICON} />} />
            <KpiTile label="Mortality Rate MTD" value={formatPct(summary.data.mortalityRatePct, 2)} tone="blush" icon={<HealthIcon className={ICON} />} />
            <KpiTile label="Net Margin" value={formatPct(summary.data.netMarginPct)} tone="mint" icon={<ReportsIcon className={ICON} />} />
          </>
        )}
        {pendingTile}
      </section>

      <div className="mt-3 grid gap-3 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <Card title="Revenue — last 12 months" meta="₹ lakh · demo series">
            <LineChart labels={MONTHS_12} values={REVENUE_12_LAKH} color="var(--color-accent)" unit="₹" formatValue={(n) => `${n.toFixed(1)}L`} />
          </Card>
        </div>
        <Card title="Farm comparison" meta="Hen-day production · demo data">
          <RankBar
            labels={DEMO_FARMS.map((f) => f.name)}
            values={DEMO_FARMS.map((f) => f.henDayPct)}
            ramp={['var(--color-chart-axis)', 'var(--color-accent-2)', 'var(--color-accent)']}
          />
        </Card>

        <div className="lg:col-span-2">
          <Card title="Egg reconciliation — last 6 months" meta="Collected vs sold vs rejected · demo series">
            <GroupedBarChart
              labels={MONTHS_6}
              seriesNames={['Collected', 'Sold', 'Rejected']}
              series={[EGG_RECON_6.collected, EGG_RECON_6.sold, EGG_RECON_6.rejected]}
              colors={['var(--color-s1)', 'var(--color-s3)', 'var(--color-s2)']}
            />
          </Card>
        </div>
        <div className="flex flex-col gap-3">
          <Card title="Feed cost" meta="₹ lakh · 6 months · demo series">
            <Sparkline labels={MONTHS_6} values={FEED_COST_6_LAKH} color="var(--color-s2)" unit="₹" />
          </Card>
          <Card title="Egg revenue" meta="₹ lakh · 6 months · demo series">
            <Sparkline labels={MONTHS_6} values={EGG_REVENUE_6_LAKH} color="var(--color-s3)" unit="₹" />
          </Card>
        </div>

        <div className="lg:col-span-2">
          <Card title="Approvals & alerts" meta="Worker entries awaiting review · in-memory demo state, not saved to the server">
            <ApprovalQueue />
          </Card>
        </div>
        <Card title="Receivables & payables" meta="Demo figures">
          <div className="flex flex-col gap-4">
            <ProgressRow label="Receivables outstanding" value={AR_AP.receivables.outstanding} pct={AR_AP.receivables.onTimePct} caption={AR_AP.receivables.label} />
            <ProgressRow label="Payables outstanding" value={AR_AP.payables.outstanding} pct={AR_AP.payables.settledPct} caption={AR_AP.payables.label} />
          </div>
        </Card>
      </div>
    </div>
  );
}
