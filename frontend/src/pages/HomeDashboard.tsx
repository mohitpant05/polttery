import { useDemoStore } from '../lib/demoStore';
import { ManagerDashboard } from './ManagerDashboard';
import { OwnerDashboard } from './OwnerDashboard';
import { SupervisorDashboard } from './SupervisorDashboard';
import { WorkerEntry } from './WorkerEntry';

export function HomeDashboard() {
  const { activeUser } = useDemoStore();
  switch (activeUser.role) {
    case 'owner':
      return <OwnerDashboard />;
    case 'manager':
      return <ManagerDashboard />;
    case 'supervisor':
      return <SupervisorDashboard />;
    case 'worker':
      return <WorkerEntry />;
  }
}
