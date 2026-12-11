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

export const ROLE_LABEL: Record<Role, string> = {
  owner: 'Owner · Tenant Admin',
  manager: 'Manager',
  supervisor: 'Shed Supervisor',
  worker: 'Worker',
};

export const ROLE_AVATAR: Record<Role, { from: string; to: string }> = {
  owner: { from: '#fbcfe8', to: '#f9a8d4' },
  manager: { from: '#bfdbfe', to: '#93c5fd' },
  supervisor: { from: '#c3f3dc', to: '#86e3b8' },
  worker: { from: '#ffd9ad', to: '#ffb877' },
};

export function roleLabel(roles: string[]): string {
  for (const r of roles) {
    if (r in ROLE_LABEL) return ROLE_LABEL[r as Role];
  }
  return roles[0] ?? 'No role assigned';
}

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

export function navForRoles(roles: string[]): NavItem[] {
  return NAV_ITEMS.filter((item) => item.roles.some((r) => roles.includes(r)));
}
