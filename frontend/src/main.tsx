import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import './lib/tenantBranding.ts'
import './lib/i18n.ts'
import App from './App.tsx'
import { AuthProvider } from './lib/auth.tsx'
import { ChartTooltipProvider } from './lib/chartTooltip.tsx'
import { DemoStoreProvider } from './lib/demoStore.tsx'

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <AuthProvider>
      <ChartTooltipProvider>
        <DemoStoreProvider>
          <App />
        </DemoStoreProvider>
      </ChartTooltipProvider>
    </AuthProvider>
  </StrictMode>,
)
