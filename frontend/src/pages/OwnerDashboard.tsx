import { useEffect, useMemo, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Card } from '../components/Card';
import { GroupedBarChart } from '../components/charts/GroupedBarChart';
import { LineChart } from '../components/charts/LineChart';
import { RankBar } from '../components/charts/RankBar';
import { Sparkline } from '../components/charts/Sparkline';
import { ApprovalQueue } from '../components/ApprovalQueue';
import { BatchesIcon, EggsIcon, FeedIcon, HealthIcon, AccountingIcon, ReportsIcon, BellIcon } from '../components/icons';
import { InlineError } from '../components/InlineError';
import { KpiTile } from '../components/KpiTile';
import { PageHeader } from '../components/PageHeader';
import { ConnectError, getOwnerSummary } from '../lib/api';
import { useAuth } from '../lib/auth';
import type { GetOwnerSummaryResponse } from '../lib/api';
import {
  AR_AP,
  DEMO_FARMS,
  EGG_RECON_6,
  EGG_REVENUE_6_LAKH,
  FEED_COST_6_LAKH,
  monthLabels12,
  REVENUE_12_LAKH,
} from '../lib/demoData';
import { useDemoStore } from '../lib/demoStore';
import { formatCount, formatInrCompact, formatLongDate, formatPct } from '../lib/format';

type SummaryState =
  | { status: 'loading' }
  | { status: 'error'; message: string }
  | { status: 'ready'; data: GetOwnerSummaryResponse };

const ICON = 'size-4';

function errorMessage(err: unknown, fallback: string): string {
  return err instanceof ConnectError ? err.message : fallback;
}

function ProgressRow({ label, value, caption, pct }: { label: string; value: string; caption: string; pct: number }) {
  const { t } = useTranslation();
  return (
    <div>
      <div className="mb-1 flex items-baseline justify-between gap-2 text-[12.5px]">
        <span className="font-semibold">{label}</span>
        <span className="font-extrabold tabular-nums">{value}</span>
      </div>
      <div
        role="progressbar"
        aria-label={t('dashboard.owner.arAp.progressAria', { label, pct, caption })}
        aria-valuemin={0}
        aria-valuemax={100}
        aria-valuenow={pct}
        className="h-2.5 overflow-hidden rounded-full bg-page-2"
      >
        <div className="h-full rounded-full bg-accent" style={{ width: `${pct}%` }} />
      </div>
      <div className="mt-1 text-[11.3px] text-ink-muted">
        {t('common.pctWithCaption', { pct, caption })}
      </div>
    </div>
  );
}

function TileSkeleton() {
  return <div aria-hidden="true" className="h-[108px] rounded-[22px] border border-border bg-page-2" />;
}

export function OwnerDashboard() {
  const { t, i18n } = useTranslation();
  const { state } = useAuth();
  const { entries } = useDemoStore();
  const months12 = useMemo(() => monthLabels12(i18n.language), [i18n.language]);
  const months6 = months12.slice(-6);
  const tenantName = state.status === 'authenticated' ? state.user.tenantName : '';
  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const [summary, setSummary] = useState<SummaryState>({ status: 'loading' });
  const [reloadKey, setReloadKey] = useState(0);

  useEffect(() => {
    let cancelled = false;
    getOwnerSummary()
      .then((data) => {
        if (!cancelled) setSummary({ status: 'ready', data });
      })
      .catch((err: unknown) => {
        if (!cancelled) setSummary({ status: 'error', message: errorMessage(err, t('common.unreachable')) });
      });
    return () => {
      cancelled = true;
    };
    // `t` is only read when a request fails.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [reloadKey]);

  function retry() {
    setSummary({ status: 'loading' });
    setReloadKey((k) => k + 1);
  }

  const pendingTile = (
    <KpiTile
      label={t('dashboard.owner.kpi.pendingApprovals')}
      value={String(pendingCount)}
      delta={t('common.liveDemoSession')}
      tone="lav"
      icon={<BellIcon className={ICON} />}
    />
  );

  return (
    <div>
      <PageHeader
        title={t('dashboard.owner.title')}
        subtitle={t('common.subtitleWithContext', { date: formatLongDate(), detail: tenantName })}
      />

      {summary.status === 'error' && (
        <InlineError title={t('dashboard.owner.metricsError')} message={summary.message} onRetry={retry} />
      )}

      <section aria-label={t('dashboard.owner.metricsAria')} aria-busy={summary.status === 'loading'} className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        {summary.status === 'loading' && Array.from({ length: 7 }, (_, i) => <TileSkeleton key={i} />)}
        {summary.status === 'ready' && (
          <>
            <KpiTile label={t('dashboard.owner.kpi.liveBirds')} value={formatCount(summary.data.liveBirdCount)} tone="mint" icon={<BatchesIcon className={ICON} />} />
            <KpiTile label={t('dashboard.owner.kpi.henDay')} value={formatPct(summary.data.henDayProductionPct)} tone="lav" icon={<EggsIcon className={ICON} />} />
            <KpiTile label={t('dashboard.owner.kpi.eggsMtd')} value={formatCount(summary.data.eggsCollectedMtd)} tone="peach" icon={<EggsIcon className={ICON} />} />
            <KpiTile label={t('dashboard.owner.kpi.eggRevenueMtd')} value={formatInrCompact(summary.data.eggRevenueMtd)} tone="blush" icon={<AccountingIcon className={ICON} />} />
            <KpiTile label={t('dashboard.owner.kpi.feedCostMtd')} value={formatInrCompact(summary.data.feedCostMtd)} tone="peach" icon={<FeedIcon className={ICON} />} />
            <KpiTile label={t('dashboard.owner.kpi.mortalityMtd')} value={formatPct(summary.data.mortalityRatePct, 2)} tone="blush" icon={<HealthIcon className={ICON} />} />
            <KpiTile label={t('dashboard.owner.kpi.netMargin')} value={formatPct(summary.data.netMarginPct)} tone="mint" icon={<ReportsIcon className={ICON} />} />
          </>
        )}
        {pendingTile}
      </section>

      <div className="mt-3 grid gap-3 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <Card title={t('dashboard.owner.revenue.title')} meta={t('dashboard.owner.revenue.meta')}>
            <LineChart labels={months12} values={REVENUE_12_LAKH} color="var(--color-accent)" unit="₹" formatValue={(n) => `${n.toFixed(1)}L`} />
          </Card>
        </div>
        <Card title={t('dashboard.owner.farmComparison.title')} meta={t('dashboard.owner.farmComparison.meta')}>
          <RankBar
            labels={DEMO_FARMS.map((f) => f.name)}
            values={DEMO_FARMS.map((f) => f.henDayPct)}
            ramp={['var(--color-chart-axis)', 'var(--color-accent-2)', 'var(--color-accent)']}
          />
        </Card>

        <div className="lg:col-span-2">
          <Card title={t('dashboard.owner.eggRecon.title')} meta={t('dashboard.owner.eggRecon.meta')}>
            <GroupedBarChart
              labels={months6}
              seriesNames={[t('charts.series.collected'), t('charts.series.sold'), t('charts.series.rejected')]}
              series={[EGG_RECON_6.collected, EGG_RECON_6.sold, EGG_RECON_6.rejected]}
              colors={['var(--color-s1)', 'var(--color-s3)', 'var(--color-s2)']}
            />
          </Card>
        </div>
        <div className="flex flex-col gap-3">
          <Card title={t('dashboard.owner.feedCost.title')} meta={t('dashboard.owner.feedCost.meta')}>
            <Sparkline labels={months6} values={FEED_COST_6_LAKH} color="var(--color-s2)" unit="₹" />
          </Card>
          <Card title={t('dashboard.owner.eggRevenue.title')} meta={t('dashboard.owner.eggRevenue.meta')}>
            <Sparkline labels={months6} values={EGG_REVENUE_6_LAKH} color="var(--color-s3)" unit="₹" />
          </Card>
        </div>

        <div className="lg:col-span-2">
          <Card
            title={t('dashboard.owner.approvals.title')}
            meta={t('dashboard.owner.approvals.meta', { note: t('dashboard.inMemoryNote') })}
          >
            <ApprovalQueue />
          </Card>
        </div>
        <Card title={t('dashboard.owner.arAp.title')} meta={t('dashboard.owner.arAp.meta')}>
          <div className="flex flex-col gap-4">
            <ProgressRow label={t('dashboard.owner.arAp.receivables')} value={AR_AP.receivables.outstanding} pct={AR_AP.receivables.onTimePct} caption={t('dashboard.owner.arAp.collectedWithinTerms')} />
            <ProgressRow label={t('dashboard.owner.arAp.payables')} value={AR_AP.payables.outstanding} pct={AR_AP.payables.settledPct} caption={t('dashboard.owner.arAp.settledThisCycle')} />
          </div>
        </Card>
      </div>
    </div>
  );
}
