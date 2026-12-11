import { useTranslation } from 'react-i18next';
import { ApprovalQueue } from '../components/ApprovalQueue';
import { Card } from '../components/Card';
import { EntryStatusBadge } from '../components/EntryStatusBadge';
import { BellIcon, EggsIcon, HealthIcon } from '../components/icons';
import { KpiTile } from '../components/KpiTile';
import { PageHeader } from '../components/PageHeader';
import { Truncate } from '../components/Truncate';
import { assignedFacilityNames, assignedFarmNames, isAssigned } from '../lib/assignment';
import { useAuth } from '../lib/auth';
import { useDemoStore } from '../lib/demoStore';
import type { EntryType, WorkerEntry } from '../lib/demoStore';
import { ENTRY_TYPE_KEY, ENTRY_UNIT_KEY } from '../lib/entryLabels';
import { formatCount, formatDateTime, formatLongDate, isToday } from '../lib/format';

const ICON = 'size-4';

function countedToday(entries: WorkerEntry[], type: EntryType) {
  const counted = entries.filter((e) => e.type === type && e.status !== 'rejected');
  const sum = (status: WorkerEntry['status']) =>
    counted.filter((e) => e.status === status).reduce((total, e) => total + e.quantity, 0);
  return { approved: sum('approved'), pending: sum('pending') };
}

export function SupervisorDashboard() {
  const { t } = useTranslation();
  const { state } = useAuth();
  const { entries } = useDemoStore();
  const assigned = state.status === 'authenticated' ? state.user.assignedFacilities : [];
  const farmLabel = assignedFarmNames(assigned).join(' · ');
  const shedLabel = assignedFacilityNames(assigned).join(' · ') || t('common.noFacilityAssigned');
  const context = assigned.length > 0 ? `${farmLabel} · ${shedLabel}` : shedLabel;
  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const todayAtShed = entries.filter((e) => isAssigned(assigned, e.farm, e.shed) && isToday(e.submittedAt));
  const eggs = countedToday(todayAtShed, 'egg_collection');
  const mortality = countedToday(todayAtShed, 'mortality');

  return (
    <div>
      <PageHeader
        title={t('dashboard.supervisor.title')}
        subtitle={t('common.subtitleWithContext', { date: formatLongDate(), detail: context })}
      />

      <section aria-label={t('dashboard.supervisor.metricsAria')} className="grid grid-cols-1 gap-3 sm:grid-cols-3">
        <KpiTile label={t('dashboard.supervisor.kpi.pendingReview')} value={String(pendingCount)} delta={t('common.liveDemoSession')} tone="lav" icon={<BellIcon className={ICON} />} />
        <KpiTile
          label={t('dashboard.supervisor.kpi.eggsToday')}
          value={formatCount(eggs.approved + eggs.pending)}
          delta={t('dashboard.supervisor.approvedPending', { approved: formatCount(eggs.approved), pending: formatCount(eggs.pending) })}
          tone="peach"
          icon={<EggsIcon className={ICON} />}
        />
        <KpiTile
          label={t('dashboard.supervisor.kpi.mortalityToday')}
          value={formatCount(mortality.approved + mortality.pending)}
          delta={t('dashboard.supervisor.approvedPending', { approved: formatCount(mortality.approved), pending: formatCount(mortality.pending) })}
          tone="blush"
          icon={<HealthIcon className={ICON} />}
        />
      </section>

      <div className="mt-3 grid gap-3 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <Card
            title={t('dashboard.supervisor.toReview.title')}
            meta={t('dashboard.supervisor.toReview.meta', { note: t('dashboard.inMemoryNote') })}
          >
            <ApprovalQueue />
          </Card>
        </div>
        <Card title={t('dashboard.supervisor.today.title')} meta={t('dashboard.supervisor.today.meta')}>
          {todayAtShed.length === 0 ? (
            <p className="text-[12.5px] text-ink-muted">{t('dashboard.supervisor.today.empty', { shed: shedLabel })}</p>
          ) : (
            <ul className="flex flex-col gap-2.5">
              {todayAtShed.map((e) => (
                <li key={e.id} className="flex items-start justify-between gap-2 text-[12.5px]">
                  <div className="min-w-0">
                    <div className="font-semibold">
                      {t(ENTRY_TYPE_KEY[e.type])} · {t('entry.quantityLine', { quantity: formatCount(e.quantity), unit: t(ENTRY_UNIT_KEY[e.type]) })}
                    </div>
                    <div className="text-[11.3px] text-ink-muted">
                      <Truncate text={e.batch} /> · {formatDateTime(e.submittedAt)}
                    </div>
                  </div>
                  <EntryStatusBadge status={e.status} />
                </li>
              ))}
            </ul>
          )}
        </Card>
      </div>
    </div>
  );
}
