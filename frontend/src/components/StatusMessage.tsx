import type { ReactNode } from 'react';

/** Announced (role) success/failure line for form results. Text, not colour alone. */
export function StatusMessage({ tone, children }: { tone: 'success' | 'error'; children: ReactNode }) {
  return (
    <p
      role={tone === 'error' ? 'alert' : 'status'}
      className={`text-[12.5px] font-semibold ${tone === 'error' ? 'text-[#b4231f]' : 'text-[#0a7a2f]'}`}
    >
      {children}
    </p>
  );
}
