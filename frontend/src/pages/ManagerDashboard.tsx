import { useTranslation } from 'react-i18next';
import { ApprovalQueue } from '../components/ApprovalQueue';
import { Card } from '../components/Card';
import { RankBar } from '../components/charts/RankBar';
import { BatchesIcon, BellIcon, EggsIcon, FeedIcon } from '../components/icons';
import { KpiTile } from '../components/KpiTile';
import { PageHeader } from '../components/PageHeader';
import { DEMO_FARMS, MANAGER_SCOPE } from '../lib/demoData';
import { assignedFarmNames } from '../lib/assignment';
import { useAuth } from '../lib/auth';
import { useDemoStore } from '../lib/demoStore';
import { formatCount, formatLongDate, formatPct } from '../lib/format';

const ICON = 'size-4';

export function ManagerDashboard() {
  const { t } = useTranslation();
  const { state } = useAuth();
  const { entries } = useDemoStore();
  const assignedFacilities = state.status === 'authenticated' ? state.user.assignedFacilities : [];
  const assignedFarms = assignedFarmNames(assignedFacilities);
  // The farm/facility comparison series are demo data keyed by farm name.
  const farms = DEMO_FARMS.filter((f) => assignedFarms.includes(f.name));
  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const avgHenDay = farms.length ? farms.reduce((sum, f) => sum + f.henDayPct, 0) / farms.length : null;
  const context = assignedFarms.length > 0 ? assignedFarms.join(' · ') : t('common.noFacilityAssigned');

  return (
    <div>
      <PageHeader
        title={t('dashboard.manager.title')}
        subtitle={t('common.subtitleWithContext', { date: formatLongDate(), detail: context })}
      />

      <section aria-label={t('dashboard.manager.metricsAria')} className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <KpiTile label={t('dashboard.manager.kpi.liveBirds')} value={formatCount(MANAGER_SCOPE.liveBirdCount)} delta={t('common.demoFigure')} tone="mint" icon={<BatchesIcon className={ICON} />} />
        <KpiTile label={t('dashboard.manager.kpi.henDay')} value={avgHenDay === null ? '—' : formatPct(avgHenDay)} delta={t('dashboard.manager.avgOfAssigned')} tone="lav" icon={<EggsIcon className={ICON} />} />
        <KpiTile label={t('dashboard.manager.kpi.pendingApprovals')} value={String(pendingCount)} delta={t('common.liveDemoSession')} tone="blush" icon={<BellIcon className={ICON} />} />
        <KpiTile label={t('dashboard.manager.kpi.feedCostMtd')} value={MANAGER_SCOPE.feedCostMtd} delta={t('common.demoFigure')} tone="peach" icon={<FeedIcon className={ICON} />} />
      </section>

      <div className="mt-3 grid gap-3 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <Card
            title={t('dashboard.manager.approvals.title')}
            meta={t('dashboard.manager.approvals.meta', { note: t('dashboard.inMemoryNote') })}
          >
            <ApprovalQueue />
          </Card>
        </div>
        <Card title={t('dashboard.manager.farmComparison.title')} meta={t('dashboard.manager.farmComparison.meta')}>
          {farms.length === 0 ? (
            <p className="text-[12.5px] text-ink-muted">{t('dashboard.manager.farmComparison.empty')}</p>
          ) : (
            <RankBar
              labels={farms.map((f) => f.name)}
              values={farms.map((f) => f.henDayPct)}
              ramp={['var(--color-chart-axis)', 'var(--color-accent-2)', 'var(--color-accent)']}
              height={40 + farms.length * 36}
            />
          )}
        </Card>
      </div>
    </div>
  );
}
