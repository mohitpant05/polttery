import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import App from './App.tsx'
import { ChartTooltipProvider } from './lib/chartTooltip.tsx'
import { DemoStoreProvider } from './lib/demoStore.tsx'

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <ChartTooltipProvider>
      <DemoStoreProvider>
        <App />
      </DemoStoreProvider>
    </ChartTooltipProvider>
  </StrictMode>,
)
