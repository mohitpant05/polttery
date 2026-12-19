export type TenantBranding = {
  key: 'patel' | 'generic';
  name: string;
  tagline: string;
  motto: string;
  logo: string;
  logoWhite: string;
  favicon: string;
  loginBg: string;
  pageTitle: string;
  demoAccounts: ReadonlyArray<{ labelKey: string; email: string }>;
  demoPassword: string;
};

const PATEL_BRANDING: TenantBranding = {
  key: 'patel',
  name: 'Patel Poultry Farm',
  tagline: 'Since 1978',
  motto: 'Cracking good eggs for 50 years — fresh from our nest to yours',
  logo: '/logo.png',
  logoWhite: '/logo-white.png',
  favicon: '/favicon.png',
  loginBg: '#0a0a0a',
  pageTitle: 'Patel Poultry Farm — Farm Operations',
  demoAccounts: [
    { labelKey: 'auth.login.demo.owner', email: 'aryan@patel.poltry' },
    { labelKey: 'auth.login.demo.manager', email: 'aryan+manager@patel.poltry' },
    { labelKey: 'auth.login.demo.supervisor', email: 'aryan+supervisor@patel.poltry' },
    { labelKey: 'auth.login.demo.worker', email: 'aryan+worker@patel.poltry' },
  ],
  demoPassword: 'Demo12345!',
};

const GENERIC_BRANDING: TenantBranding = {
  key: 'generic',
  name: 'FarmOps',
  tagline: 'Poultry Farm Management',
  motto: 'Modern tools for modern farms',
  logo: '/logo-generic.svg',
  logoWhite: '/logo-generic-white.svg',
  favicon: '/favicon.svg',
  loginBg: '#1e293b',
  pageTitle: 'FarmOps — Poultry Farm Management',
  demoAccounts: [
    { labelKey: 'auth.login.demo.owner', email: 'demo-owner@farmops.app' },
    { labelKey: 'auth.login.demo.manager', email: 'demo-manager@farmops.app' },
    { labelKey: 'auth.login.demo.supervisor', email: 'demo-supervisor@farmops.app' },
    { labelKey: 'auth.login.demo.worker', email: 'demo-worker@farmops.app' },
  ],
  demoPassword: 'Demo12345!',
};

const HOSTNAME_MAP: Record<string, TenantBranding> = {
  'patel.mepant.com': PATEL_BRANDING,
};

function resolve(): TenantBranding {
  const hostname = typeof window !== 'undefined' ? window.location.hostname : '';
  if (HOSTNAME_MAP[hostname]) return HOSTNAME_MAP[hostname];
  if (hostname === 'localhost' || hostname === '127.0.0.1') return PATEL_BRANDING;
  return GENERIC_BRANDING;
}

export const branding = resolve();

if (typeof document !== 'undefined') {
  document.title = branding.pageTitle;
  const link = document.querySelector<HTMLLinkElement>('link[rel="icon"]');
  if (link) link.href = branding.favicon;
}
