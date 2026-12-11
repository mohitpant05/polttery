/** Static placeholder block (no shimmer animation: low-end devices). */
export function Skeleton({ className = 'h-16' }: { className?: string }) {
  return <div aria-hidden="true" className={`rounded-[16px] border border-border bg-page-2 ${className}`} />;
}
