import type { EntryType } from './demoStore';

export const ENTRY_TYPE_LABEL: Record<EntryType, string> = {
  egg_collection: 'Egg collection',
  mortality: 'Mortality',
};

export const ENTRY_UNIT: Record<EntryType, string> = {
  egg_collection: 'eggs',
  mortality: 'birds',
};
