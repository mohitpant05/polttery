import type { ParseKeys, TFunction } from 'i18next';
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

const ROLE_LABEL_KEY = {
  owner: 'roles.owner',
  manager: 'roles.manager',
  supervisor: 'roles.supervisor',
  worker: 'roles.worker',
} as const satisfies Record<Role, string>;

function isRole(name: string): name is Role {
  return name in ROLE_LABEL_KEY;
}

export const ROLE_AVATAR: Record<Role, { from: string; to: string }> = {
  owner: { from: '#fbcfe8', to: '#f9a8d4' },
  manager: { from: '#bfdbfe', to: '#93c5fd' },
  supervisor: { from: '#c3f3dc', to: '#86e3b8' },
  worker: { from: '#ffd9ad', to: '#ffb877' },
};

/** Display name of the user's primary role. A custom role name comes from the API and is shown as-is. */
export function roleLabel(roles: string[], t: TFunction): string {
  for (const r of roles) {
    if (isRole(r)) return t(ROLE_LABEL_KEY[r]);
  }
  return roles[0] ?? t('roles.none');
}

export type NavItem = {
  labelKey: ParseKeys;
  path: string;
  icon: ComponentType<SVGProps<SVGSVGElement>>;
  roles: Role[];
};

export const NAV_ITEMS: NavItem[] = [
  { labelKey: 'nav.dashboard', path: '/', icon: DashboardIcon, roles: ['owner', 'manager', 'supervisor', 'worker'] },
  { labelKey: 'nav.farms', path: '/farms', icon: FarmsIcon, roles: ['owner', 'manager'] },
  { labelKey: 'nav.batches', path: '/batches', icon: BatchesIcon, roles: ['owner', 'manager', 'supervisor'] },
  { labelKey: 'nav.eggs', path: '/eggs', icon: EggsIcon, roles: ['owner', 'manager', 'supervisor', 'worker'] },
  { labelKey: 'nav.feed', path: '/feed', icon: FeedIcon, roles: ['owner', 'manager', 'supervisor'] },
  { labelKey: 'nav.health', path: '/health', icon: HealthIcon, roles: ['owner', 'manager', 'supervisor', 'worker'] },
  { labelKey: 'nav.accounting', path: '/accounting', icon: AccountingIcon, roles: ['owner', 'manager'] },
  { labelKey: 'nav.reports', path: '/reports', icon: ReportsIcon, roles: ['owner', 'manager'] },
  { labelKey: 'nav.settings', path: '/settings', icon: SettingsIcon, roles: ['owner'] },
];

export function navForRoles(roles: string[]): NavItem[] {
  return NAV_ITEMS.filter((item) => item.roles.some((r) => roles.includes(r)));
}
