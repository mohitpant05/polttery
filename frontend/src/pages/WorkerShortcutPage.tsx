import { useAuth } from '../lib/auth';
import type { EntryType } from '../lib/demoStore';
import { PlaceholderPage } from './PlaceholderPage';
import { WorkerEntry } from './WorkerEntry';

export function WorkerShortcutPage({ action, path }: { action: EntryType; path: string }) {
  const { state } = useAuth();
  if (state.status === 'authenticated' && state.user.roles.includes('worker')) {
    return <WorkerEntry key={action} initialAction={action} />;
  }
  return <PlaceholderPage path={path} />;
}
