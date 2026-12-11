import { useState } from 'react';
import type { ReactNode } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { Avatar } from './Avatar';
import { Truncate } from './Truncate';
import { BellIcon, ChevronDownIcon, MenuIcon } from './icons';
import { useDemoStore } from '../lib/demoStore';
import { navForRole } from '../lib/roles';

const TENANT_NAME = 'Sundar Poultry Group';
const LEGAL_ENTITY_NAME = 'Sundar Agro Pvt Ltd';

function BrandMark() {
  return (
    <div
      role="img"
      aria-label={`${TENANT_NAME} logo`}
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

function EntitySwitcher() {
  return (
    <button
      type="button"
      title={LEGAL_ENTITY_NAME}
      className="flex items-center justify-between gap-2 rounded-[10px] border border-border bg-white/70 px-3 py-2.5 text-left text-[12.5px] shadow-sm"
    >
      <span>
        <span className="block text-[10.5px] font-semibold uppercase tracking-wide text-ink-muted">
          Legal entity
        </span>
        <Truncate text={LEGAL_ENTITY_NAME} className="font-semibold" />
      </span>
      <ChevronDownIcon className="size-3.5 shrink-0" />
    </button>
  );
}

function NavList({ onNavigate }: { onNavigate?: () => void }) {
  const { activeUser } = useDemoStore();
  const location = useLocation();
  const items = navForRole(activeUser.role);

  return (
    <nav className="flex flex-1 flex-col gap-0.5">
      {items.map((item) => {
        const active = location.pathname === item.path;
        return (
          <Link
            key={item.path}
            to={item.path}
            onClick={onNavigate}
            title={item.label}
            className={
              'flex items-center gap-2.5 rounded-[11px] px-3 py-2.5 text-[13.3px] font-medium ' +
              (active
                ? 'bg-gradient-to-br from-accent to-accent-2 text-white shadow-[0_8px_18px_-8px_rgba(79,70,229,0.55)]'
                : 'text-ink-2 hover:bg-accent/5')
            }
          >
            <item.icon className={'size-[17px] shrink-0 ' + (active ? 'opacity-100' : 'opacity-75')} />
            <Truncate text={item.label} max={22} />
          </Link>
        );
      })}
    </nav>
  );
}

function UserChip() {
  const { activeUser } = useDemoStore();
  return (
    <div className="flex items-center gap-2.5 rounded-[10px] border border-border bg-white/70 p-2.5">
      <Avatar label={activeUser.name} from={activeUser.avatarFrom} to={activeUser.avatarTo} />
      <div className="min-w-0">
        <Truncate text={activeUser.name} className="block text-[12.5px] font-semibold" />
        <Truncate text={activeUser.roleLabel} max={22} className="block text-[10.5px] text-ink-muted" />
      </div>
    </div>
  );
}

function RoleSwitcher() {
  const { activeUser, users, switchUser } = useDemoStore();
  return (
    <label className="flex flex-col gap-1 text-[11px] text-ink-muted">
      <span className="font-semibold uppercase tracking-wide">Demo: viewing as</span>
      <select
        value={activeUser.id}
        onChange={(e) => switchUser(e.target.value)}
        title="Switch demo user to preview role-based access"
        className="rounded-[10px] border border-border bg-white/70 px-2.5 py-2 text-[12.5px] font-semibold text-ink"
      >
        {users.map((u) => (
          <option key={u.id} value={u.id}>
            {u.name} — {u.roleLabel}
          </option>
        ))}
      </select>
    </label>
  );
}

export function AppShell({ children }: { children: ReactNode }) {
  const [drawerOpen, setDrawerOpen] = useState(false);
  const { activeUser, entries } = useDemoStore();
  const pendingCount = entries.filter((e) => e.status === 'pending').length;
  const showBadge = (activeUser.role === 'manager' || activeUser.role === 'supervisor') && pendingCount > 0;

  return (
    <div className="flex min-h-dvh flex-col md:flex-row">
      <aside className="sticky top-0 hidden h-dvh w-64 shrink-0 flex-col gap-5 border-r border-border p-4 md:flex">
        <div className="flex items-center gap-2.5 px-2 py-1">
          <BrandMark />
          <div className="min-w-0">
            <Truncate text={TENANT_NAME} max={20} className="block text-[14.5px] font-bold" />
            <span className="text-[11px] text-ink-muted">Farm Operations Platform</span>
          </div>
        </div>
        <EntitySwitcher />
        <NavList />
        <RoleSwitcher />
        <UserChip />
      </aside>

      <header className="sticky top-0 z-30 flex items-center justify-between border-b border-border bg-white/80 p-3 backdrop-blur md:hidden">
        <div className="flex items-center gap-2">
          <button
            type="button"
            title="Open navigation menu"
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
          title={showBadge ? `${pendingCount} pending approvals` : 'Notifications'}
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
            <EntitySwitcher />
            <NavList onNavigate={() => setDrawerOpen(false)} />
            <RoleSwitcher />
            <UserChip />
          </div>
        </div>
      )}

      <main className="min-w-0 flex-1 p-3 pb-6 md:p-7">{children}</main>
    </div>
  );
}
