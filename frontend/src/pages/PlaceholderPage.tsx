import { useTranslation } from 'react-i18next';
import { Card } from '../components/Card';
import { PageHeader } from '../components/PageHeader';
import { useAuth } from '../lib/auth';
import { NAV_ITEMS, roleLabel } from '../lib/roles';

/**
 * The shared "No access" state. Used by PlaceholderPage for roles that may not
 * see a section at all, and by real pages (Farms, Batches) when the signed-in
 * user lacks the permission to view them.
 */
export function NoAccess({ path }: { path: string }) {
  const { t } = useTranslation();
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const item = NAV_ITEMS.find((n) => n.path === path);
  const title = item ? t(item.labelKey) : t('placeholder.pageFallback');

  return (
    <div>
      <PageHeader title={title} />
      <Card title={t('placeholder.noAccess')}>
        <p className="text-[12.5px] text-ink-2">
          {t('placeholder.noAccessBody', { role: roleLabel(state.user.roles, t), title })}
        </p>
      </Card>
    </div>
  );
}

export function PlaceholderPage({ path }: { path: string }) {
  const { t } = useTranslation();
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const { roles } = state.user;

  const item = NAV_ITEMS.find((n) => n.path === path);
  const allowed = item?.roles.some((r) => roles.includes(r)) ?? false;
  if (!allowed) return <NoAccess path={path} />;

  const title = item ? t(item.labelKey) : t('placeholder.pageFallback');
  return (
    <div>
      <PageHeader title={title} />
      <Card title={t('placeholder.comingSoon')}>
        <p className="text-[12.5px] text-ink-2">{t('placeholder.notBuilt', { title })}</p>
      </Card>
    </div>
  );
}
