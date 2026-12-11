import { createContext, useContext, useMemo, useReducer } from 'react';
import type { ReactNode } from 'react';

export type EntryType = 'egg_collection' | 'mortality';
export type EntryStatus = 'pending' | 'approved' | 'rejected';

export type WorkerEntry = {
  id: string;
  type: EntryType;
  farm: string;
  shed: string;
  batch: string;
  quantity: number;
  note: string;
  submittedBy: string;
  submittedByName: string;
  submittedAt: string;
  status: EntryStatus;
  reviewedBy?: string;
  reviewedByName?: string;
  reviewedAt?: string;
  rejectionReason?: string;
};

const initialEntries: WorkerEntry[] = [
  {
    id: 'e-1003',
    type: 'egg_collection',
    farm: 'Patel Layer Farm',
    shed: 'Shed A',
    batch: 'Batch PL-01',
    quantity: 3480,
    note: 'Morning collection — 11 Dec',
    submittedBy: 'seed-suresh',
    submittedByName: 'Suresh Patel',
    submittedAt: new Date(Date.now() - 1000 * 60 * 45).toISOString(),
    status: 'pending',
  },
  {
    id: 'e-1004',
    type: 'mortality',
    farm: 'Patel Layer Farm',
    shed: 'Shed B',
    batch: 'Batch PL-02',
    quantity: 7,
    note: 'Heat stress — afternoon check',
    submittedBy: 'seed-suresh',
    submittedByName: 'Suresh Patel',
    submittedAt: new Date(Date.now() - 1000 * 60 * 30).toISOString(),
    status: 'pending',
  },
  {
    id: 'e-1005',
    type: 'egg_collection',
    farm: 'Patel Layer Farm',
    shed: 'Shed B',
    batch: 'Batch PL-02',
    quantity: 2860,
    note: 'Morning collection — 11 Dec',
    submittedBy: 'seed-suresh',
    submittedByName: 'Suresh Patel',
    submittedAt: new Date(Date.now() - 1000 * 60 * 20).toISOString(),
    status: 'pending',
  },
  {
    id: 'e-1006',
    type: 'mortality',
    farm: 'Patel Layer Farm',
    shed: 'Shed C',
    batch: 'Batch PL-03',
    quantity: 3,
    note: 'Unknown cause',
    submittedBy: 'seed-suresh',
    submittedByName: 'Suresh Patel',
    submittedAt: new Date(Date.now() - 1000 * 60 * 10).toISOString(),
    status: 'pending',
  },
  {
    id: 'e-1007',
    type: 'egg_collection',
    farm: 'Patel Layer Farm',
    shed: 'Shed C',
    batch: 'Batch PL-03',
    quantity: 3250,
    note: 'Morning collection — 11 Dec',
    submittedBy: 'seed-suresh',
    submittedByName: 'Suresh Patel',
    submittedAt: new Date(Date.now() - 1000 * 60 * 5).toISOString(),
    status: 'pending',
  },
  {
    id: 'e-1001',
    type: 'egg_collection',
    farm: 'Patel Layer Farm',
    shed: 'Shed A',
    batch: 'Batch PL-01',
    quantity: 2140,
    note: 'Morning collection',
    submittedBy: 'seed-suresh',
    submittedByName: 'Suresh Patel',
    submittedAt: new Date(Date.now() - 1000 * 60 * 60 * 3).toISOString(),
    status: 'approved',
    reviewedBy: 'seed-ravi',
    reviewedByName: 'Ravi Patel',
    reviewedAt: new Date(Date.now() - 1000 * 60 * 60 * 2).toISOString(),
  },
  {
    id: 'e-1002',
    type: 'mortality',
    farm: 'Patel Layer Farm',
    shed: 'Shed A',
    batch: 'Batch PL-01',
    quantity: 4,
    note: 'Found during evening rounds',
    submittedBy: 'seed-suresh',
    submittedByName: 'Suresh Patel',
    submittedAt: new Date(Date.now() - 1000 * 60 * 60 * 20).toISOString(),
    status: 'rejected',
    reviewedBy: 'seed-ravi',
    reviewedByName: 'Ravi Patel',
    reviewedAt: new Date(Date.now() - 1000 * 60 * 60 * 18).toISOString(),
    rejectionReason: 'Count does not match shed register — please recount and resubmit.',
  },
];

type Action =
  | { type: 'submit_entry'; entry: Omit<WorkerEntry, 'id' | 'status' | 'submittedAt'> }
  | {
      type: 'review_entry';
      id: string;
      status: 'approved' | 'rejected';
      reviewerId: string;
      reviewerName: string;
      reason?: string;
    };

type State = {
  entries: WorkerEntry[];
};

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case 'submit_entry': {
      const entry: WorkerEntry = {
        ...action.entry,
        id: `e-${Math.random().toString(36).slice(2, 8)}`,
        status: 'pending',
        submittedAt: new Date().toISOString(),
      };
      return { ...state, entries: [entry, ...state.entries] };
    }
    case 'review_entry':
      return {
        ...state,
        entries: state.entries.map((entry) =>
          entry.id === action.id
            ? {
                ...entry,
                status: action.status,
                reviewedBy: action.reviewerId,
                reviewedByName: action.reviewerName,
                reviewedAt: new Date().toISOString(),
                rejectionReason: action.status === 'rejected' ? action.reason : undefined,
              }
            : entry,
        ),
      };
    default:
      return state;
  }
}

type DemoContextValue = {
  entries: WorkerEntry[];
  submitEntry: (entry: Omit<WorkerEntry, 'id' | 'status' | 'submittedAt'>) => void;
  reviewEntry: (
    id: string,
    status: 'approved' | 'rejected',
    reviewerId: string,
    reviewerName: string,
    reason?: string,
  ) => void;
};

const DemoContext = createContext<DemoContextValue | null>(null);

export function DemoStoreProvider({ children }: { children: ReactNode }) {
  const [state, dispatch] = useReducer(reducer, { entries: initialEntries });

  const value = useMemo<DemoContextValue>(
    () => ({
      entries: state.entries,
      submitEntry: (entry) => dispatch({ type: 'submit_entry', entry }),
      reviewEntry: (id, status, reviewerId, reviewerName, reason) =>
        dispatch({ type: 'review_entry', id, status, reviewerId, reviewerName, reason }),
    }),
    [state],
  );

  return <DemoContext.Provider value={value}>{children}</DemoContext.Provider>;
}

export function useDemoStore(): DemoContextValue {
  const ctx = useContext(DemoContext);
  if (!ctx) throw new Error('useDemoStore must be used within DemoStoreProvider');
  return ctx;
}
