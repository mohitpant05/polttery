import { ApprovalQueue } from '../components/ApprovalQueue';
import { Card } from '../components/Card';
import { RankBar } from '../components/charts/RankBar';
import { BatchesIcon, BellIcon, EggsIcon, FeedIcon } from '../components/icons';
import { KpiTile } from '../components/KpiTile';
import { PageHeader } from '../components/PageHeader';
import { DEMO_FARMS, MANAGER_SCOPE } from '../lib/demoData';
import { assignmentParts } from '../lib/assignment';
import { useAuth } from '../lib/auth';
import { demoAssignmentFor } from '../lib/demoAssignment';
import { useDemoStore } from '../lib/demoStore';
import { formatCount, formatLongDate, formatPct } from '../lib/format';

const ICON = 'size-4';

export function ManagerDashboard() {
  const { state } = useAuth();
  const { entries } = useDemoStore();
  const roles = state.status === 'authenticated' ? state.user.roles : [];
  const assigned = assignmentParts(demoAssignmentFor(roles));
  const farms = DEMO_FARMS.filter((f) => assigned.includes(f.name));
  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const avgHenDay = farms.length ? farms.reduce((sum, f) => sum + f.henDayPct, 0) / farms.length : null;

  return (
    <div>
      <PageHeader title="My farms" subtitle={`${formatLongDate()} · ${assigned.join(' · ')}`} />

      <section aria-label="Key metrics for assigned farms" className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <KpiTile label="Live Birds (assigned)" value={formatCount(MANAGER_SCOPE.liveBirdCount)} delta="Demo figure" tone="mint" icon={<BatchesIcon className={ICON} />} />
        <KpiTile label="Hen-Day Production" value={avgHenDay === null ? '—' : formatPct(avgHenDay)} delta="Average of assigned farms" tone="lav" icon={<EggsIcon className={ICON} />} />
        <KpiTile label="Pending Approvals" value={String(pendingCount)} delta="Live — this demo session" tone="blush" icon={<BellIcon className={ICON} />} />
        <KpiTile label="Feed Cost MTD" value={MANAGER_SCOPE.feedCostMtd} delta="Demo figure" tone="peach" icon={<FeedIcon className={ICON} />} />
      </section>

      <div className="mt-3 grid gap-3 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <Card title="Approvals" meta="Worker entries awaiting review · in-memory demo state, not saved to the server">
            <ApprovalQueue />
          </Card>
        </div>
        <Card title="Farm comparison" meta="Hen-day production · your farms · demo data">
          {farms.length === 0 ? (
            <p className="text-[12.5px] text-ink-muted">No farms are assigned to you yet.</p>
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
