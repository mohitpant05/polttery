import { useTranslation } from 'react-i18next';
import { Card } from '../components/Card';
import { PageHeader } from '../components/PageHeader';
import { Skeleton } from '../components/Skeleton';
import { getEggStock, listEggCollections, listEggSales, listMortality } from '../lib/api';
import { useAuth } from '../lib/auth';
import { formatCount } from '../lib/format';
import { useLoad } from '../lib/useLoad';
import { NoAccess } from './PlaceholderPage';

function ReportsContent() {
  const { t } = useTranslation();
  const loadError = t('common.unreachable');
  const stock = useLoad(getEggStock, loadError);
  const collections = useLoad(listEggCollections, loadError);
  const sales = useLoad(listEggSales, loadError);
  const mortality = useLoad(listMortality, loadError);

  const isLoading = stock.state.status === 'loading';

  // Compute summary stats
  const totalStock = stock.state.status === 'ready'
    ? stock.state.data.reduce((s, e) => s + parseInt(e.quantity, 10), 0)
    : 0;
  const totalCollected = collections.state.status === 'ready'
    ? collections.state.data.reduce((s, c) => s + c.lines.reduce((ls, l) => ls + parseInt(String(l.quantity), 10), 0), 0)
    : 0;
  const totalSold = sales.state.status === 'ready'
    ? sales.state.data.reduce((s, sl) => s + sl.lines.reduce((ls, l) => ls + parseInt(String(l.quantity), 10), 0), 0)
    : 0;
  const totalMortality = mortality.state.status === 'ready'
    ? mortality.state.data.filter(m => m.status === 'approved').reduce((s, m) => s + parseInt(m.quantity, 10), 0)
    : 0;

  return (
    <div className="mx-auto max-w-4xl space-y-6 p-4 md:p-6">
      <PageHeader title={t('reports.title')} subtitle={t('reports.subtitle')} />

      {isLoading && (
        <>
          <Skeleton />
          <Skeleton />
          <Skeleton />
        </>
      )}

      {!isLoading && (
        <>
          <div className="grid gap-4 grid-cols-2 md:grid-cols-4">
            <Card title={t('reports.kpi.eggStock')}>
              <p className="text-[22px] font-bold">{formatCount(String(totalStock))}</p>
            </Card>
            <Card title={t('reports.kpi.collected')}>
              <p className="text-[22px] font-bold">{formatCount(String(totalCollected))}</p>
            </Card>
            <Card title={t('reports.kpi.sold')}>
              <p className="text-[22px] font-bold">{formatCount(String(totalSold))}</p>
            </Card>
            <Card title={t('reports.kpi.mortality')}>
              <p className="text-[22px] font-bold">{formatCount(String(totalMortality))}</p>
            </Card>
          </div>

          {/* Egg stock breakdown */}
          {stock.state.status === 'ready' && stock.state.data.length > 0 && (
            <Card title={t('reports.stockBreakdown')}>
              <table className="w-full text-left text-[13px]">
                <thead><tr className="border-b border-border text-[11px] font-medium uppercase tracking-wider text-ink-muted">
                  <th className="pb-2 pr-4">{t('reports.grade')}</th>
                  <th className="pb-2 pr-4">{t('reports.facility')}</th>
                  <th className="pb-2 text-right">{t('reports.quantity')}</th>
                </tr></thead>
                <tbody>
                  {stock.state.data.map((e, i) => (
                    <tr key={i} className="border-b border-border/50">
                      <td className="py-1.5 pr-4">{e.gradeName}</td>
                      <td className="py-1.5 pr-4">{e.facilityName}</td>
                      <td className="py-1.5 text-right font-mono">{formatCount(e.quantity)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </Card>
          )}
        </>
      )}
    </div>
  );
}

export function ReportsPage() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const has = (c: string) => state.user.permissions.includes(c);
  if (!has('reports.view') && !has('eggs.view') && !has('health.view')) return <NoAccess path="/reports" />;
  return <ReportsContent />;
}
