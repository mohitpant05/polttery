const dash = '—';

function toNumber(value: string | number): number | null {
  const n = typeof value === 'number' ? value : Number(value);
  return Number.isFinite(n) ? n : null;
}

export function formatCount(value: string | number): string {
  const n = toNumber(value);
  return n === null ? dash : n.toLocaleString('en-IN');
}

export function formatPct(value: string | number, digits = 1): string {
  const n = toNumber(value);
  return n === null ? dash : `${n.toFixed(digits)}%`;
}

export function formatInrCompact(value: string | number): string {
  const n = toNumber(value);
  if (n === null) return dash;
  if (Math.abs(n) >= 1e7) return `₹${(n / 1e7).toFixed(2)}Cr`;
  if (Math.abs(n) >= 1e5) return `₹${(n / 1e5).toFixed(1)}L`;
  return `₹${n.toLocaleString('en-IN', { maximumFractionDigits: 0 })}`;
}

export function formatDateTime(iso: string): string {
  return new Date(iso).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' });
}

export function isToday(iso: string, now: Date = new Date()): boolean {
  return new Date(iso).toDateString() === now.toDateString();
}

export function formatLongDate(date: Date = new Date()): string {
  return date.toLocaleDateString('en-IN', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });
}
