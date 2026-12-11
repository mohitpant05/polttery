import type { ReactNode } from 'react';

export function Card({
  title,
  meta,
  action,
  children,
}: {
  title: ReactNode;
  meta?: string;
  action?: ReactNode;
  children: ReactNode;
}) {
  return (
    <div className="rounded-[22px] border border-border bg-surface p-[18px] pb-3.5 shadow-[0_1px_2px_rgba(23,21,34,0.04),0_12px_32px_-12px_rgba(23,21,34,0.14)]">
      <div className="mb-3 flex items-center justify-between gap-2.5">
        <div>
          <h3 className="text-[14px] font-bold">{title}</h3>
          {meta && <div className="mt-0.5 text-[11.3px] text-ink-muted">{meta}</div>}
        </div>
        {action}
      </div>
      {children}
    </div>
  );
}
