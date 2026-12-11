import { useState } from 'react';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router-dom';
import { Avatar } from './Avatar';
import { LanguageSwitcher } from './LanguageSwitcher';
import { Truncate } from './Truncate';
import { BellIcon, ChevronDownIcon, MenuIcon } from './icons';
import { useAuth } from '../lib/auth';
import { useDemoStore } from '../lib/demoStore';
import { navForRoles, roleLabel, ROLE_AVATAR, type Role } from '../lib/roles';

const TENANT_NAME = 'Sundar Poultry Group';

function BrandMark() {
  const { t } = useTranslation();
  return (
    <div
      role="img"
      aria-label={t('shell.brandLogo', { name: TENANT_NAME })}
      title={TENANT_NAME}
      className="flex size-9 shrink-0 items-center justify-center rounded-[10px] bg-gradient-to-br from-mint-from to-mint-to"
    >
      <svg viewBox="0 0 24 24" fill="none" stroke="#0f5132" strokeWidth={2} className="size-[18px]">
        <path d="M4 12l4-7 4 7-4 7-4-7z" />
        <path d="M12 12l4-7 4 7-4 7-4-7z" />
      </svg>
    </div>
  );
}

function EntitySwitcher({ tenantName }: { tenantName: string }) {
  const { t } = useTranslation();
  return (
    <button
      type="button"
      title={tenantName}
      className="flex items-center justify-between gap-2 rounded-[10px] border border-border bg-white/70 px-3 py-2.5 text-left text-[12.5px] shadow-sm"
    >
      <span>
        <span className="block text-[10.5px] font-semibold uppercase tracking-wide text-ink-muted">
          {t('shell.legalEntity')}
        </span>
        <Truncate text={tenantName} className="font-semibold" />
      </span>
      <ChevronDownIcon className="size-3.5 shrink-0" />
    </button>
  );
}

function NavList({ roles, onNavigate }: { roles: string[]; onNavigate?: () => void }) {
  const { t } = useTranslation();
  const location = useLocation();
  const items = navForRoles(roles);

  return (
    <nav className="flex flex-1 flex-col gap-0.5">
      {items.map((item) => {
        const active = location.pathname === item.path;
        const label = t(item.labelKey);
        return (
          <Link
            key={item.path}
            to={item.path}
            onClick={onNavigate}
            title={label}
            className={
              'flex items-center gap-2.5 rounded-[11px] px-3 py-2.5 text-[13.3px] font-medium ' +
              (active
                ? 'bg-gradient-to-br from-accent to-accent-2 text-white shadow-[0_8px_18px_-8px_rgba(79,70,229,0.55)]'
                : 'text-ink-2 hover:bg-accent/5')
            }
          >
            <item.icon className={'size-[17px] shrink-0 ' + (active ? 'opacity-100' : 'opacity-75')} />
            <Truncate text={label} max={22} />
          </Link>
        );
      })}
    </nav>
  );
}

function UserChip({ displayName, roles }: { displayName: string; roles: string[] }) {
  const { t } = useTranslation();
  const { logout } = useAuth();
  const avatar = ROLE_AVATAR[(roles[0] as Role) ?? 'worker'] ?? ROLE_AVATAR.worker;
  return (
    <div className="flex items-center gap-2.5 rounded-[10px] border border-border bg-white/70 p-2.5">
      <Avatar label={displayName} from={avatar.from} to={avatar.to} />
      <div className="min-w-0 flex-1">
        <Truncate text={displayName} className="block text-[12.5px] font-semibold" />
        <Truncate text={roleLabel(roles, t)} max={22} className="block text-[10.5px] text-ink-muted" />
      </div>
      <button
        type="button"
        title={t('shell.logOut')}
        onClick={() => void logout()}
        className="shrink-0 rounded-[8px] border border-border bg-white px-2 py-1.5 text-[11px] font-semibold text-ink-2"
      >
        {t('shell.logOut')}
      </button>
    </div>
  );
}

export function AppShell({ children }: { children: ReactNode }) {
  const { t } = useTranslation();
  const [drawerOpen, setDrawerOpen] = useState(false);
  const { state } = useAuth();
  const { entries } = useDemoStore();
  if (state.status !== 'authenticated') return null;
  const { displayName, tenantName, roles } = state.user;

  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const showBadge = (roles.includes('manager') || roles.includes('supervisor')) && pendingCount > 0;

  return (
    <div className="flex min-h-dvh flex-col md:flex-row">
      <aside className="sticky top-0 hidden h-dvh w-64 shrink-0 flex-col gap-5 border-r border-border p-4 md:flex">
        <div className="flex items-center gap-2.5 px-2 py-1">
          <BrandMark />
          <div className="min-w-0">
            <Truncate text={TENANT_NAME} max={20} className="block text-[14.5px] font-bold" />
            <span className="text-[11px] text-ink-muted">{t('app.name')}</span>
          </div>
        </div>
        <EntitySwitcher tenantName={tenantName} />
        <NavList roles={roles} />
        <LanguageSwitcher />
        <UserChip displayName={displayName} roles={roles} />
      </aside>

      <header className="sticky top-0 z-30 flex items-center justify-between border-b border-border bg-white/80 p-3 backdrop-blur md:hidden">
        <div className="flex items-center gap-2">
          <button
            type="button"
            title={t('shell.openMenu')}
            onClick={() => setDrawerOpen(true)}
            className="flex size-9 items-center justify-center rounded-[10px] border border-border bg-white"
          >
            <MenuIcon className="size-[18px]" />
          </button>
          <BrandMark />
          <Truncate text={TENANT_NAME} max={16} className="text-[13.5px] font-bold" />
        </div>
        <button
          type="button"
          title={showBadge ? t('shell.pendingApprovals', { count: pendingCount }) : t('shell.notifications')}
          className="relative flex size-9 items-center justify-center rounded-[10px] border border-border bg-white"
        >
          <BellIcon className="size-[17px]" />
          {showBadge && (
            <span className="absolute -right-1 -top-1 flex h-4 min-w-4 items-center justify-center rounded-full bg-critical px-1 text-[9.5px] font-bold text-white">
              {pendingCount}
            </span>
          )}
        </button>
      </header>

      {drawerOpen && (
        <div className="fixed inset-0 z-40 flex md:hidden">
          <div className="absolute inset-0 bg-black/30" onClick={() => setDrawerOpen(false)} aria-hidden="true" />
          <div className="relative flex h-dvh w-72 flex-col gap-5 bg-page p-4 shadow-xl">
            <div className="flex items-center gap-2.5 px-2 py-1">
              <BrandMark />
              <Truncate text={TENANT_NAME} max={20} className="text-[14.5px] font-bold" />
            </div>
            <EntitySwitcher tenantName={tenantName} />
            <NavList roles={roles} onNavigate={() => setDrawerOpen(false)} />
            <LanguageSwitcher />
            <UserChip displayName={displayName} roles={roles} />
          </div>
        </div>
      )}

      <main className="min-w-0 flex-1 p-3 pb-6 md:p-7">{children}</main>
    </div>
  );
}
