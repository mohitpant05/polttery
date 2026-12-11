export const DEMO_FARMS = [
  { name: 'Rampur Layer Farm', henDayPct: 91.2 },
  { name: 'Greenfield Farm', henDayPct: 88.7 },
  { name: 'Hillcrest Rearing', henDayPct: 86.1 },
  { name: 'Sundar East Unit', henDayPct: 84.5 },
  { name: 'Lakeview Farm', henDayPct: 79.8 },
];

// Demo series run Dec..Nov. Month names are locale formatting (Intl), not copy.
const MONTH_INDEXES_12 = [11, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

export function monthLabels12(locale: string): string[] {
  const fmt = new Intl.DateTimeFormat(locale, { month: 'short', timeZone: 'UTC' });
  return MONTH_INDEXES_12.map((m) => fmt.format(new Date(Date.UTC(2000, m, 1))));
}

// ₹ lakh; last six months are sold eggs × ~₹3.15 so the charts agree with each other.
export const REVENUE_12_LAKH = [31.0, 30.2, 31.8, 33.5, 34.9, 35.6, 36.5, 37.5, 38.4, 38.1, 39.4, 40.3];
export const EGG_REVENUE_6_LAKH = REVENUE_12_LAKH.slice(-6);
export const FEED_COST_6_LAKH = [15.8, 16.3, 16.9, 16.7, 17.4, 17.9];

export const EGG_RECON_6 = {
  collected: [1_210_000, 1_240_000, 1_270_000, 1_260_000, 1_300_000, 1_330_000],
  sold: [1_160_000, 1_190_000, 1_220_000, 1_210_000, 1_250_000, 1_280_000],
  rejected: [21_000, 22_000, 24_000, 23_000, 25_000, 26_000],
};

export const AR_AP = {
  receivables: { outstanding: '₹18.4L', onTimePct: 72 },
  payables: { outstanding: '₹9.6L', settledPct: 55 },
};

export const MANAGER_SCOPE = {
  liveBirdCount: 31_640,
  feedCostMtd: '₹7.9L',
};

export const BATCH_OPTIONS = ['Batch R3-04', 'Batch R3-05', 'Batch R3-06'];
