import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { BrowserRouter, Navigate, Outlet, Route, Routes } from 'react-router-dom';
import { AppShell } from './components/AppShell';
import { useAuth } from './lib/auth';
import { BatchesPage } from './pages/BatchesPage';
import { EggsPage } from './pages/EggsPage';
import { FarmsPage } from './pages/FarmsPage';
import { FeedPage } from './pages/FeedPage';
import { HealthPage } from './pages/HealthPage';
import { AccountingPage } from './pages/AccountingPage';
import { ReportsPage } from './pages/ReportsPage';
import { HomeDashboard } from './pages/HomeDashboard';
import { Login } from './pages/Login';
import { PlaceholderPage } from './pages/PlaceholderPage';

const PLACEHOLDER_PATHS = ['/settings'];

function ShellLayout() {
  return (
    <AppShell>
      <Outlet />
    </AppShell>
  );
}

function RequireAuth() {
  const { t } = useTranslation();
  const { state } = useAuth();
  if (state.status === 'loading') {
    return (
      <div className="flex min-h-dvh items-center justify-center text-[13px] text-ink-muted">{t('common.loading')}</div>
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
          <Route path="/farms" element={<FarmsPage />} />
          <Route path="/batches" element={<BatchesPage />} />
          <Route path="/eggs" element={<EggsPage />} />
          <Route path="/health" element={<HealthPage />} />
          <Route path="/feed" element={<FeedPage />} />
          <Route path="/accounting" element={<AccountingPage />} />
          <Route path="/reports" element={<ReportsPage />} />
          {PLACEHOLDER_PATHS.map((path) => (
            <Route key={path} path={path} element={<PlaceholderPage path={path} />} />
          ))}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </BrowserRouter>
  );
}
