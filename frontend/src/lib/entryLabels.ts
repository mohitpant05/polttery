import type { EntryType } from './demoStore';

// Translation keys, not display strings: resolve with t() at the call site.
// (Locale keys are camelCase: i18next treats "_" in a key as a context separator.)
export const ENTRY_TYPE_KEY = {
  egg_collection: 'entry.type.eggCollection',
  mortality: 'entry.type.mortality',
} as const satisfies Record<EntryType, string>;

export const ENTRY_UNIT_KEY = {
  egg_collection: 'entry.unit.eggCollection',
  mortality: 'entry.unit.mortality',
} as const satisfies Record<EntryType, string>;

export const ENTRY_QUANTITY_LABEL_KEY = {
  egg_collection: 'worker.entry.quantity.eggCollection',
  mortality: 'worker.entry.quantity.mortality',
} as const satisfies Record<EntryType, string>;

export const ENTRY_ACTION_KEY = {
  egg_collection: {
    title: 'worker.entry.actions.eggCollection.title',
    hint: 'worker.entry.actions.eggCollection.hint',
  },
  mortality: {
    title: 'worker.entry.actions.mortality.title',
    hint: 'worker.entry.actions.mortality.hint',
  },
} as const satisfies Record<EntryType, { title: string; hint: string }>;
