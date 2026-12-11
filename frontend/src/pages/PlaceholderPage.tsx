import { Card } from '../components/Card';
import { PageHeader } from '../components/PageHeader';
import { useDemoStore } from '../lib/demoStore';
import { NAV_ITEMS } from '../lib/roles';

export function PlaceholderPage({ path }: { path: string }) {
  const { activeUser } = useDemoStore();
  const item = NAV_ITEMS.find((n) => n.path === path);
  const title = item?.label ?? 'Page';
  const allowed = item?.roles.includes(activeUser.role) ?? false;

  return (
    <div>
      <PageHeader title={title} />
      <Card title={allowed ? 'Coming in a later phase' : 'No access'}>
        <p className="text-[12.5px] text-ink-2">
          {allowed
            ? `${title} is not built yet.`
            : `Your role (${activeUser.roleLabel}) does not have access to ${title}.`}
        </p>
      </Card>
    </div>
  );
}
