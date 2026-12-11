import { useAuth } from '../lib/auth';
import { ManagerDashboard } from './ManagerDashboard';
import { OwnerDashboard } from './OwnerDashboard';
import { SupervisorDashboard } from './SupervisorDashboard';
import { WorkerEntry } from './WorkerEntry';

export function HomeDashboard() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const { roles } = state.user;

  if (roles.includes('owner')) return <OwnerDashboard />;
  if (roles.includes('manager')) return <ManagerDashboard />;
  if (roles.includes('supervisor')) return <SupervisorDashboard />;
  return <WorkerEntry />;
}
