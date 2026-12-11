import type { ComponentType, SVGProps } from 'react';
import {
  AccountingIcon,
  BatchesIcon,
  DashboardIcon,
  EggsIcon,
  FarmsIcon,
  FeedIcon,
  HealthIcon,
  ReportsIcon,
  SettingsIcon,
} from '../components/icons';

export type Role = 'owner' | 'manager' | 'supervisor' | 'worker';

export type DemoUser = {
  id: string;
  name: string;
  role: Role;
  roleLabel: string;
  assignment: string;
  avatarFrom: string;
  avatarTo: string;
};

export const DEMO_USERS: DemoUser[] = [
  {
    id: 'owner-1',
    name: 'Pranav Mittal',
    role: 'owner',
    roleLabel: 'Owner · Tenant Admin',
    assignment: 'All farms · Sundar Agro Pvt Ltd',
    avatarFrom: '#fbcfe8',
    avatarTo: '#f9a8d4',
  },
  {
    id: 'manager-1',
    name: 'Asha Rao',
    role: 'manager',
    roleLabel: 'Manager',
    assignment: 'Rampur Layer Farm · Greenfield Shed 2',
    avatarFrom: '#bfdbfe',
    avatarTo: '#93c5fd',
  },
  {
    id: 'supervisor-1',
    name: 'Vikram Shah',
    role: 'supervisor',
    roleLabel: 'Shed Supervisor',
    assignment: 'Rampur Layer Farm · Shed 3',
    avatarFrom: '#c3f3dc',
    avatarTo: '#86e3b8',
  },
  {
    id: 'worker-1',
    name: 'Ramesh Kumar',
    role: 'worker',
    roleLabel: 'Worker',
    assignment: 'Rampur Layer Farm · Shed 3',
    avatarFrom: '#ffd9ad',
    avatarTo: '#ffb877',
  },
];

export type NavItem = {
  label: string;
  path: string;
  icon: ComponentType<SVGProps<SVGSVGElement>>;
  roles: Role[];
};

export const NAV_ITEMS: NavItem[] = [
  { label: 'Dashboard', path: '/', icon: DashboardIcon, roles: ['owner', 'manager', 'supervisor', 'worker'] },
  { label: 'Farms & Facilities', path: '/farms', icon: FarmsIcon, roles: ['owner', 'manager'] },
  { label: 'Batches', path: '/batches', icon: BatchesIcon, roles: ['owner', 'manager', 'supervisor'] },
  { label: 'Egg Production', path: '/eggs', icon: EggsIcon, roles: ['owner', 'manager', 'supervisor', 'worker'] },
  { label: 'Feed & Inventory', path: '/feed', icon: FeedIcon, roles: ['owner', 'manager', 'supervisor'] },
  { label: 'Health & Mortality', path: '/health', icon: HealthIcon, roles: ['owner', 'manager', 'supervisor', 'worker'] },
  { label: 'Accounting', path: '/accounting', icon: AccountingIcon, roles: ['owner', 'manager'] },
  { label: 'Reports', path: '/reports', icon: ReportsIcon, roles: ['owner', 'manager'] },
  { label: 'Settings', path: '/settings', icon: SettingsIcon, roles: ['owner'] },
];

export function navForRole(role: Role): NavItem[] {
  return NAV_ITEMS.filter((item) => item.roles.includes(role));
}
