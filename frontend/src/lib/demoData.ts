export const DEMO_FARMS = [
  { name: 'Patel Layer Farm', henDayPct: 91.2 },
  { name: 'Patel Rearing Unit', henDayPct: 88.7 },
  { name: 'Patel North Farm', henDayPct: 86.1 },
  { name: 'Patel East Unit', henDayPct: 84.5 },
  { name: 'Patel South Farm', henDayPct: 79.8 },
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

export type RevenueView = 'year' | 'month' | 'date';

export const REVENUE_VIEWS: Record<RevenueView, { labels: string[]; values: number[]; unit: string; format: (n: number) => string }> = {
  year: {
    labels: ['FY 22-23', 'FY 23-24', 'FY 24-25', 'FY 25-26', 'FY 26-27'],
    values: [312.0, 348.5, 389.2, 420.6, 280.4],
    unit: '₹',
    format: (n) => `${n.toFixed(0)}L`,
  },
  month: {
    labels: ['Dec', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov'],
    values: REVENUE_12_LAKH,
    unit: '₹',
    format: (n) => `${n.toFixed(1)}L`,
  },
  date: {
    labels: ['1 Dec', '2 Dec', '3 Dec', '4 Dec', '5 Dec', '6 Dec', '7 Dec', '8 Dec', '9 Dec', '10 Dec', '11 Dec'],
    values: [0, 0, 0, 0, 0, 1.34, 0.84, 0.93, 0.95, 1.20, 0],
    unit: '₹',
    format: (n) => `${n.toFixed(2)}L`,
  },
};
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

export const BATCH_OPTIONS = ['Batch PL-01', 'Batch PL-02', 'Batch PL-03'];

export type FacilityBreakdown = { facility: string; value: string; detail?: string };

export const KPI_BREAKDOWNS: Record<string, { title: string; rows: FacilityBreakdown[] }> = {
  liveBirds: {
    title: 'Live Bird Count by Facility',
    rows: [
      { facility: 'Shed A', value: '17,765', detail: 'Batch PL-01 · placed 18,000 · 235 mortality' },
      { facility: 'Shed B', value: '14,989', detail: 'Batch PL-02 · placed 15,000 · 11 mortality' },
      { facility: 'Shed C', value: '19,390', detail: 'Batch PL-03 · placed 19,400 · 10 mortality' },
    ],
  },
  henDay: {
    title: 'Hen-Day Production % by Facility',
    rows: [
      { facility: 'Shed A', value: '91.2%', detail: 'Avg 4,350 eggs / 17,765 hens' },
      { facility: 'Shed B', value: '88.4%', detail: 'Avg 2,850 eggs / 14,989 hens' },
      { facility: 'Shed C', value: '89.1%', detail: 'Avg 3,480 eggs / 19,390 hens' },
    ],
  },
  eggsMtd: {
    title: 'Eggs Collected MTD by Facility',
    rows: [
      { facility: 'Shed A', value: '95,370', detail: '14 sessions · Grade A: 72,150 · Grade B: 18,230 · Grade C: 390' },
      { facility: 'Shed B', value: '45,320', detail: '8 sessions · Grade A: 36,700 · Grade B: 5,240' },
      { facility: 'Shed C', value: '34,610', detail: '6 sessions (est.)' },
    ],
  },
  eggRevenue: {
    title: 'Egg Revenue MTD by Customer',
    rows: [
      { facility: 'Shah Traders', value: '₹25,440', detail: '2 orders · Grade A + B' },
      { facility: 'Desai Eggs Wholesale', value: '₹8,400', detail: '1 order · Grade A' },
      { facility: 'Mehta Retail', value: '₹9,300', detail: '1 order · Grade A + B' },
      { facility: 'Joshi Hotels', value: '₹9,540', detail: '1 order · Grade A + B' },
    ],
  },
  feedCost: {
    title: 'Feed Cost MTD by Type',
    rows: [
      { facility: 'Layer Feed (Standard)', value: '₹45,800', detail: '1,400 kg received · ₹32.50–33.00/kg' },
      { facility: 'Grower Feed', value: '₹11,500', detail: '400 kg received · ₹28.75/kg' },
      { facility: 'Pre-Layer Feed', value: '₹0', detail: 'No receipts this month' },
    ],
  },
  mortality: {
    title: 'Mortality by Facility',
    rows: [
      { facility: 'Shed A', value: '35', detail: 'Heat stress: 15 · Unknown: 8 · Respiratory: 12' },
      { facility: 'Shed B', value: '11', detail: 'Predator: 5 · Unknown: 6' },
      { facility: 'Shed C', value: '10', detail: 'Heat stress: 10' },
    ],
  },
  netMargin: {
    title: 'P&L Breakdown (MTD)',
    rows: [
      { facility: 'Egg Sales Revenue', value: '₹52,680', detail: '5 sales' },
      { facility: 'Feed Cost', value: '−₹57,300', detail: '3 purchases' },
      { facility: 'Labour & Operations', value: '−₹45,000', detail: 'First week wages' },
      { facility: 'Transport', value: '−₹8,500', detail: 'Egg deliveries' },
      { facility: 'Utilities', value: '−₹12,000', detail: 'Electricity' },
      { facility: 'Medicine', value: '−₹3,200', detail: 'Enrofloxacin' },
    ],
  },
};
