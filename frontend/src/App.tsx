import type { ReactNode } from 'react';
import { BrowserRouter, Navigate, Outlet, Route, Routes } from 'react-router-dom';
import { AppShell } from './components/AppShell';
import { useAuth } from './lib/auth';
import { HomeDashboard } from './pages/HomeDashboard';
import { Login } from './pages/Login';
import { PlaceholderPage } from './pages/PlaceholderPage';
import { WorkerShortcutPage } from './pages/WorkerShortcutPage';

const PLACEHOLDER_PATHS = ['/farms', '/batches', '/feed', '/accounting', '/reports', '/settings'];

function ShellLayout() {
  return (
    <AppShell>
      <Outlet />
    </AppShell>
  );
}

function RequireAuth() {
  const { state } = useAuth();
  if (state.status === 'loading') {
    return (
      <div className="flex min-h-dvh items-center justify-center text-[13px] text-ink-muted">Loading…</div>
    );
  }
  if (state.status === 'unauthenticated') return <Navigate to="/login" replace />;
  return <ShellLayout />;
}

function RedirectIfAuthed({ children }: { children: ReactNode }) {
  const { state } = useAuth();
  if (state.status === 'authenticated') return <Navigate to="/" replace />;
  return <>{children}</>;
}

export default function App() {
  return (
    <BrowserRouter>
      <Routes>
        <Route
          path="/login"
          element={
            <RedirectIfAuthed>
              <Login />
            </RedirectIfAuthed>
          }
        />
        <Route element={<RequireAuth />}>
          <Route index element={<HomeDashboard />} />
          <Route path="/eggs" element={<WorkerShortcutPage action="egg_collection" path="/eggs" />} />
          <Route path="/health" element={<WorkerShortcutPage action="mortality" path="/health" />} />
          {PLACEHOLDER_PATHS.map((path) => (
            <Route key={path} path={path} element={<PlaceholderPage path={path} />} />
          ))}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </BrowserRouter>
  );
}
