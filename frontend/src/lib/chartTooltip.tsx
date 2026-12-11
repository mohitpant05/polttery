import { createContext, useContext, useMemo, useRef, useState } from 'react';
import type { ReactNode } from 'react';

type TooltipState = {
  visible: boolean;
  x: number;
  y: number;
  content: ReactNode;
};

type TooltipApi = {
  show: (clientX: number, clientY: number, content: ReactNode) => void;
  hide: () => void;
};

const TooltipContext = createContext<TooltipApi | null>(null);

export function ChartTooltipProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<TooltipState>({ visible: false, x: 0, y: 0, content: null });
  const frame = useRef<number | null>(null);

  const api = useMemo<TooltipApi>(
    () => ({
      show: (clientX, clientY, content) => {
        if (frame.current) cancelAnimationFrame(frame.current);
        frame.current = requestAnimationFrame(() => {
          setState({ visible: true, x: clientX + 14, y: clientY - 34, content });
        });
      },
      hide: () => setState((s) => ({ ...s, visible: false })),
    }),
    [],
  );

  return (
    <TooltipContext.Provider value={api}>
      {children}
      {state.visible && (
        <div
          className="pointer-events-none fixed z-[70] whitespace-nowrap rounded-[9px] bg-ink px-2.5 py-1.5 text-[11.5px] leading-relaxed text-white shadow-lg"
          style={{ left: state.x, top: state.y }}
        >
          {state.content}
        </div>
      )}
    </TooltipContext.Provider>
  );
}

export function useChartTooltip(): TooltipApi {
  const ctx = useContext(TooltipContext);
  if (!ctx) throw new Error('useChartTooltip must be used within ChartTooltipProvider');
  return ctx;
}
