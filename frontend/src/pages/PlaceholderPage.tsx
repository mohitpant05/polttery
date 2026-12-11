import { Card } from '../components/Card';
import { PageHeader } from '../components/PageHeader';
import { useAuth } from '../lib/auth';
import { NAV_ITEMS, roleLabel } from '../lib/roles';

export function PlaceholderPage({ path }: { path: string }) {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const { roles } = state.user;

  const item = NAV_ITEMS.find((n) => n.path === path);
  const title = item?.label ?? 'Page';
  const allowed = item?.roles.some((r) => roles.includes(r)) ?? false;

  return (
    <div>
      <PageHeader title={title} />
      <Card title={allowed ? 'Coming in a later phase' : 'No access'}>
        <p className="text-[12.5px] text-ink-2">
          {allowed ? `${title} is not built yet.` : `Your role (${roleLabel(roles)}) does not have access to ${title}.`}
        </p>
      </Card>
    </div>
  );
}
