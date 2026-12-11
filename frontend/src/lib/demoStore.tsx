import { createContext, useContext, useMemo, useReducer } from 'react';
import type { ReactNode } from 'react';
import { DEMO_USERS, type DemoUser, type Role } from './roles';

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
  submittedAt: string;
  status: EntryStatus;
  reviewedBy?: string;
  reviewedAt?: string;
  rejectionReason?: string;
};

const initialEntries: WorkerEntry[] = [
  {
    id: 'e-1001',
    type: 'egg_collection',
    farm: 'Rampur Layer Farm',
    shed: 'Shed 3',
    batch: 'Batch R3-04',
    quantity: 2140,
    note: 'Morning collection',
    submittedBy: 'worker-1',
    submittedAt: new Date(Date.now() - 1000 * 60 * 60 * 3).toISOString(),
    status: 'approved',
    reviewedBy: 'supervisor-1',
    reviewedAt: new Date(Date.now() - 1000 * 60 * 60 * 2).toISOString(),
  },
  {
    id: 'e-1002',
    type: 'mortality',
    farm: 'Rampur Layer Farm',
    shed: 'Shed 3',
    batch: 'Batch R3-04',
    quantity: 4,
    note: 'Found during evening rounds',
    submittedBy: 'worker-1',
    submittedAt: new Date(Date.now() - 1000 * 60 * 60 * 20).toISOString(),
    status: 'rejected',
    reviewedBy: 'supervisor-1',
    reviewedAt: new Date(Date.now() - 1000 * 60 * 60 * 18).toISOString(),
    rejectionReason: 'Count does not match shed register — please recount and resubmit.',
  },
];

type Action =
  | { type: 'switch_user'; userId: string }
  | { type: 'submit_entry'; entry: Omit<WorkerEntry, 'id' | 'status' | 'submittedAt'> }
  | { type: 'review_entry'; id: string; status: 'approved' | 'rejected'; reviewerId: string; reason?: string };

type State = {
  activeUserId: string;
  entries: WorkerEntry[];
};

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case 'switch_user':
      return { ...state, activeUserId: action.userId };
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
  activeUser: DemoUser;
  users: DemoUser[];
  entries: WorkerEntry[];
  switchUser: (userId: string) => void;
  submitEntry: (entry: Omit<WorkerEntry, 'id' | 'status' | 'submittedAt'>) => void;
  reviewEntry: (id: string, status: 'approved' | 'rejected', reason?: string) => void;
};

const DemoContext = createContext<DemoContextValue | null>(null);

export function DemoStoreProvider({ children }: { children: ReactNode }) {
  const [state, dispatch] = useReducer(reducer, { activeUserId: 'owner-1', entries: initialEntries });

  const value = useMemo<DemoContextValue>(() => {
    const activeUser = DEMO_USERS.find((u) => u.id === state.activeUserId) ?? DEMO_USERS[0];
    return {
      activeUser,
      users: DEMO_USERS,
      entries: state.entries,
      switchUser: (userId: string) => dispatch({ type: 'switch_user', userId }),
      submitEntry: (entry) => dispatch({ type: 'submit_entry', entry }),
      reviewEntry: (id, status, reason) =>
        dispatch({ type: 'review_entry', id, status, reviewerId: state.activeUserId, reason }),
    };
  }, [state]);

  return <DemoContext.Provider value={value}>{children}</DemoContext.Provider>;
}

export function useDemoStore(): DemoContextValue {
  const ctx = useContext(DemoContext);
  if (!ctx) throw new Error('useDemoStore must be used within DemoStoreProvider');
  return ctx;
}

export function pendingCountFor(entries: WorkerEntry[], role: Role): number {
  if (role !== 'manager' && role !== 'supervisor') return 0;
  return entries.filter((e) => e.status === 'pending').length;
}
