import { BrowserRouter, Navigate, Outlet, Route, Routes } from 'react-router-dom';
import { AppShell } from './components/AppShell';
import { HomeDashboard } from './pages/HomeDashboard';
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

export default function App() {
  return (
    <BrowserRouter>
      <Routes>
        <Route element={<ShellLayout />}>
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
