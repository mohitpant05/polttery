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

const RELATIVE_UNITS: { unit: Intl.RelativeTimeFormatUnit; seconds: number }[] = [
  { unit: 'day', seconds: 86_400 },
  { unit: 'hour', seconds: 3_600 },
  { unit: 'minute', seconds: 60 },
];

/**
 * "3 hours ago" in the given UI language. Locale-aware via Intl (no English
 * words live here); `now` is injectable for tests. Under a minute, and any
 * timestamp in the future (clock skew), reads as "now".
 */
export function formatRelativeTime(iso: string, locale: string, now: Date = new Date()): string {
  const then = new Date(iso).getTime();
  if (!Number.isFinite(then)) return dash;
  const formatter = new Intl.RelativeTimeFormat(locale, { numeric: 'auto' });
  const diffSeconds = Math.round((then - now.getTime()) / 1000);
  const past = Math.min(diffSeconds, 0);
  for (const { unit, seconds } of RELATIVE_UNITS) {
    if (Math.abs(past) >= seconds) return formatter.format(Math.trunc(past / seconds), unit);
  }
  return formatter.format(0, 'second');
}
