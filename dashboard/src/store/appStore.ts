import { create } from 'zustand';
import type { DataMode, BatchSnapshotInfo, CurrentUser } from '../types/mainframe';

interface AppState {
  dataMode: DataMode;
  businessDate: string;
  snapshotInfo: BatchSnapshotInfo | null;
  currentUser: CurrentUser | null;
  setDataMode: (mode: DataMode) => void;
  setBusinessDate: (date: string) => void;
  setSnapshotInfo: (info: BatchSnapshotInfo) => void;
  setCurrentUser: (user: CurrentUser | null) => void;
  logout: () => void;
}

const SAVED_USER_KEY = 'lnguard_session_user';

function getInitialUser(): CurrentUser | null {
  try {
    const raw = localStorage.getItem(SAVED_USER_KEY);
    if (raw) {
      return JSON.parse(raw);
    }
  } catch {
    // ignore
  }
  return null;
}

export const useAppStore = create<AppState>((set) => ({
  dataMode: 'BATCH_SNAPSHOT',
  businessDate: '2026-11-04',
  snapshotInfo: {
    runId: 'T261109A',
    businessDate: '2026-11-04',
    snapshotGeneratedAt: '2026-11-09T23:17:00Z',
    membersCovered: ['M1', 'M2', 'M3', 'M4', 'M5'],
    freshnessMins: 0,
  },
  currentUser: getInitialUser(),
  setDataMode: (mode) => set({ dataMode: mode }),
  setBusinessDate: (date) => set({ businessDate: date }),
  setSnapshotInfo: (info) => set({ snapshotInfo: info }),
  setCurrentUser: (user) => {
    if (user) {
      try { localStorage.setItem(SAVED_USER_KEY, JSON.stringify(user)); } catch {}
    } else {
      try { localStorage.removeItem(SAVED_USER_KEY); } catch {}
    }
    set({ currentUser: user });
  },
  logout: () => {
    try { localStorage.removeItem(SAVED_USER_KEY); } catch {}
    set({ currentUser: null });
  },
}));
