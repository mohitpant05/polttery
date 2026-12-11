import { useState } from 'react';
import type { FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Button } from '../components/Button';
import { Card } from '../components/Card';
import { SelectField, TextField } from '../components/Field';
import { InlineError } from '../components/InlineError';
import { PageHeader } from '../components/PageHeader';
import { Skeleton } from '../components/Skeleton';
import { StatusMessage } from '../components/StatusMessage';
import { Truncate } from '../components/Truncate';
import { createFacility, createFarm, FACILITY_TYPES, listFacilities, listFarms } from '../lib/api';
import type { Facility, FacilityType, Farm } from '../lib/api';
import { useAuth } from '../lib/auth';
import { serverMessage, useLoad } from '../lib/useLoad';
import { NoAccess } from './PlaceholderPage';

// Locale keys are camelCase (see lib/entryLabels.ts); the wire values are the backend enum.
const FACILITY_TYPE_KEY = {
  layer_shed: 'farms.facilityType.layerShed',
  brooder_shed: 'farms.facilityType.brooderShed',
  rearing_shed: 'farms.facilityType.rearingShed',
  hatchery: 'farms.facilityType.hatchery',
  godown: 'farms.facilityType.godown',
  other: 'farms.facilityType.other',
} as const satisfies Record<FacilityType, string>;

type FarmsData = { farms: Farm[]; facilities: Facility[] };

function AddFarmForm({ onAdded }: { onAdded: (name: string) => void }) {
  const { t } = useTranslation();
  const [name, setName] = useState('');
  const [legalEntityId, setLegalEntityId] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function onSubmit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    const trimmed = name.trim();
    if (trimmed === '') {
      setError(t('farms.required', { field: t('farms.addFarm.name') }));
      return;
    }
    setBusy(true);
    setError(null);
    try {
      const farm = await createFarm(trimmed, legalEntityId.trim() || undefined);
      setName('');
      setLegalEntityId('');
      onAdded(farm.name);
    } catch (err) {
      // Input is kept so a recoverable failure does not lose what was typed.
      setError(serverMessage(err) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form onSubmit={(e) => void onSubmit(e)} noValidate className="grid gap-3 sm:grid-cols-2">
      <TextField label={t('farms.addFarm.name')} value={name} onChange={(e) => setName(e.target.value)} maxLength={120} required />
      <TextField
        label={t('farms.addFarm.legalEntityIdOptional')}
        value={legalEntityId}
        onChange={(e) => setLegalEntityId(e.target.value)}
        autoComplete="off"
      />
      {error && (
        <div className="sm:col-span-2">
          <StatusMessage tone="error">{error}</StatusMessage>
        </div>
      )}
      <div className="sm:col-span-2">
        <Button type="submit" disabled={busy}>
          {busy ? t('farms.addFarm.submitting') : t('farms.addFarm.submit')}
        </Button>
      </div>
    </form>
  );
}

function AddFacilityForm({ farmId, onAdded }: { farmId: string; onAdded: (name: string) => void }) {
  const { t } = useTranslation();
  const [facilityType, setFacilityType] = useState<FacilityType>('layer_shed');
  const [name, setName] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function onSubmit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    const trimmed = name.trim();
    if (trimmed === '') {
      setError(t('farms.required', { field: t('farms.addFacility.name') }));
      return;
    }
    setBusy(true);
    setError(null);
    try {
      const facility = await createFacility(farmId, facilityType, trimmed);
      setName('');
      onAdded(facility.name);
    } catch (err) {
      setError(serverMessage(err) ?? t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form onSubmit={(e) => void onSubmit(e)} noValidate className="mt-2 grid gap-3 sm:grid-cols-2">
      <SelectField
        label={t('farms.addFacility.type')}
        value={facilityType}
        onChange={(e) => setFacilityType(e.target.value as FacilityType)}
      >
        {FACILITY_TYPES.map((type) => (
          <option key={type} value={type}>
            {t(FACILITY_TYPE_KEY[type])}
          </option>
        ))}
      </SelectField>
      <TextField label={t('farms.addFacility.name')} value={name} onChange={(e) => setName(e.target.value)} maxLength={120} required />
      {error && (
        <div className="sm:col-span-2">
          <StatusMessage tone="error">{error}</StatusMessage>
        </div>
      )}
      <div className="sm:col-span-2">
        <Button type="submit" disabled={busy}>
          {busy ? t('farms.addFacility.submitting') : t('farms.addFacility.submit')}
        </Button>
      </div>
    </form>
  );
}

function FacilityList({ facilities }: { facilities: Facility[] }) {
  const { t } = useTranslation();
  return (
    <ul className="flex flex-col gap-1.5">
      {facilities.map((f) => (
        <li key={f.id} className="flex items-center justify-between gap-2 rounded-[12px] bg-page-2 px-3 py-2 text-[12.5px]">
          <Truncate text={f.name} className="font-semibold" />
          <span className="shrink-0 text-[11.5px] text-ink-muted">{t(FACILITY_TYPE_KEY[f.facilityType] ?? FACILITY_TYPE_KEY.other)}</span>
        </li>
      ))}
    </ul>
  );
}

function FarmsContent({
  canViewFarms,
  canViewFacilities,
  canCreateFarm,
  canCreateFacility,
}: {
  canViewFarms: boolean;
  canViewFacilities: boolean;
  canCreateFarm: boolean;
  canCreateFacility: boolean;
}) {
  const { t } = useTranslation();
  const [notice, setNotice] = useState<string | null>(null);
  const { state, reload } = useLoad<FarmsData>(
    async () => {
      const [farms, facilities] = await Promise.all([
        canViewFarms ? listFarms() : Promise.resolve([]),
        canViewFacilities ? listFacilities() : Promise.resolve([]),
      ]);
      return { farms, facilities };
    },
    t('common.unreachable'),
  );

  return (
    <div>
      <PageHeader title={t('nav.farms')} subtitle={t('farms.subtitle')} />

      {notice && (
        <div className="mb-3">
          <StatusMessage tone="success">{notice}</StatusMessage>
        </div>
      )}

      {state.status === 'error' && <InlineError title={t('farms.loadError')} message={state.message} onRetry={reload} />}

      {canCreateFarm && (
        <div className="mb-3">
          <Card title={t('farms.addFarm.title')}>
            <AddFarmForm
              onAdded={(name) => {
                setNotice(t('farms.addFarm.success', { name }));
                reload();
              }}
            />
          </Card>
        </div>
      )}

      <section aria-busy={state.status === 'loading'} aria-label={t('nav.farms')} className="flex flex-col gap-3">
        {state.status === 'loading' && (
          <>
            <Skeleton className="h-28" />
            <Skeleton className="h-28" />
          </>
        )}

        {state.status === 'ready' && canViewFarms && state.data.farms.length === 0 && (
          <p className="rounded-[16px] border border-border bg-surface p-4 text-[12.5px] text-ink-muted">{t('farms.empty')}</p>
        )}

        {state.status === 'ready' &&
          canViewFarms &&
          state.data.farms.map((farm) => {
            const facilities = state.data.facilities.filter((f) => f.farmId === farm.id);
            return (
              <Card key={farm.id} title={<Truncate text={farm.name} />}>
                {canViewFacilities &&
                  (facilities.length === 0 ? (
                    <p className="text-[12.5px] text-ink-muted">{t('farms.noFacilities')}</p>
                  ) : (
                    <FacilityList facilities={facilities} />
                  ))}
                {canCreateFacility && (
                  <details className="mt-3">
                    <summary className="min-h-11 cursor-pointer text-[12.5px] font-bold text-accent">
                      {t('farms.addFacility.title')}
                    </summary>
                    <AddFacilityForm
                      farmId={farm.id}
                      onAdded={(name) => {
                        setNotice(t('farms.addFacility.success', { name }));
                        reload();
                      }}
                    />
                  </details>
                )}
              </Card>
            );
          })}

        {/* facilities.view without farms.view: no farm names to group by, so list them flat. */}
        {state.status === 'ready' && !canViewFarms && (
          <Card title={t('farms.facilitiesHeading')}>
            {state.data.facilities.length === 0 ? (
              <p className="text-[12.5px] text-ink-muted">{t('farms.noFacilities')}</p>
            ) : (
              <FacilityList facilities={state.data.facilities} />
            )}
          </Card>
        )}
      </section>
    </div>
  );
}

export function FarmsPage() {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  const has = (code: string) => state.user.permissions.includes(code);
  const canViewFarms = has('farms.view');
  const canViewFacilities = has('facilities.view');
  if (!canViewFarms && !canViewFacilities) return <NoAccess path="/farms" />;

  return (
    <FarmsContent
      canViewFarms={canViewFarms}
      canViewFacilities={canViewFacilities}
      // Creating needs something to attach to in the UI: a farm to list it under.
      canCreateFarm={canViewFarms && has('farms.create')}
      canCreateFacility={canViewFarms && has('facilities.create')}
    />
  );
}
