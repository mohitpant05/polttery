import { ApprovalQueue } from '../components/ApprovalQueue';
import { Card } from '../components/Card';
import { EntryStatusBadge } from '../components/EntryStatusBadge';
import { BellIcon, EggsIcon, HealthIcon } from '../components/icons';
import { KpiTile } from '../components/KpiTile';
import { PageHeader } from '../components/PageHeader';
import { Truncate } from '../components/Truncate';
import { assignmentParts } from '../lib/assignment';
import { useAuth } from '../lib/auth';
import { demoAssignmentFor } from '../lib/demoAssignment';
import { useDemoStore } from '../lib/demoStore';
import type { EntryType, WorkerEntry } from '../lib/demoStore';
import { ENTRY_TYPE_LABEL, ENTRY_UNIT } from '../lib/entryLabels';
import { formatCount, formatDateTime, formatLongDate, isToday } from '../lib/format';

const ICON = 'size-4';

function countedToday(entries: WorkerEntry[], type: EntryType) {
  const counted = entries.filter((e) => e.type === type && e.status !== 'rejected');
  const sum = (status: WorkerEntry['status']) =>
    counted.filter((e) => e.status === status).reduce((total, e) => total + e.quantity, 0);
  return { approved: sum('approved'), pending: sum('pending') };
}

export function SupervisorDashboard() {
  const { state } = useAuth();
  const { entries } = useDemoStore();
  const roles = state.status === 'authenticated' ? state.user.roles : [];
  const [farm, shed] = assignmentParts(demoAssignmentFor(roles));
  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const todayAtShed = entries.filter((e) => e.farm === farm && e.shed === shed && isToday(e.submittedAt));
  const eggs = countedToday(todayAtShed, 'egg_collection');
  const mortality = countedToday(todayAtShed, 'mortality');

  return (
    <div>
      <PageHeader title="Shed overview" subtitle={`${formatLongDate()} · ${farm} · ${shed}`} />

      <section aria-label="Key metrics for your shed" className="grid grid-cols-1 gap-3 sm:grid-cols-3">
        <KpiTile label="Pending my review" value={String(pendingCount)} delta="Live — this demo session" tone="lav" icon={<BellIcon className={ICON} />} />
        <KpiTile
          label="Today's egg collection"
          value={formatCount(eggs.approved + eggs.pending)}
          delta={`${formatCount(eggs.approved)} approved · ${formatCount(eggs.pending)} pending`}
          tone="peach"
          icon={<EggsIcon className={ICON} />}
        />
        <KpiTile
          label="Mortality today"
          value={formatCount(mortality.approved + mortality.pending)}
          delta={`${formatCount(mortality.approved)} approved · ${formatCount(mortality.pending)} pending`}
          tone="blush"
          icon={<HealthIcon className={ICON} />}
        />
      </section>

      <div className="mt-3 grid gap-3 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <Card title="Entries to review" meta="Approve or reject worker submissions · in-memory demo state, not saved to the server">
            <ApprovalQueue />
          </Card>
        </div>
        <Card title="Today at your shed" meta="Collection and mortality · feed entries are not in the demo store yet">
          {todayAtShed.length === 0 ? (
            <p className="text-[12.5px] text-ink-muted">Nothing has been recorded at {shed} today.</p>
          ) : (
            <ul className="flex flex-col gap-2.5">
              {todayAtShed.map((e) => (
                <li key={e.id} className="flex items-start justify-between gap-2 text-[12.5px]">
                  <div className="min-w-0">
                    <div className="font-semibold">
                      {ENTRY_TYPE_LABEL[e.type]} · {formatCount(e.quantity)} {ENTRY_UNIT[e.type]}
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
