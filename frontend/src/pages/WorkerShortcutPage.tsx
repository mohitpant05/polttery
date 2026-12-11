import { useDemoStore } from '../lib/demoStore';
import type { EntryType } from '../lib/demoStore';
import { PlaceholderPage } from './PlaceholderPage';
import { WorkerEntry } from './WorkerEntry';

export function WorkerShortcutPage({ action, path }: { action: EntryType; path: string }) {
  const { activeUser } = useDemoStore();
  if (activeUser.role === 'worker') return <WorkerEntry key={action} initialAction={action} />;
  return <PlaceholderPage path={path} />;
}
