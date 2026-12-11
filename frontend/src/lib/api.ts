/**
 * Hand-written minimal Connect-RPC JSON unary client, until the generated
 * buf/connect-es client (buf.gen.yaml -> frontend/src/gen) is wired into
 * the frontend build. Speaks the same wire protocol a generated client
 * would (POST {service}/{method}, JSON codec), so swapping this out later
 * is a drop-in replacement, not a contract change.
 */
export class ConnectError extends Error {
  readonly code: string;

  constructor(message: string, code: string) {
    super(message);
    this.name = 'ConnectError';
    this.code = code;
  }
}

function readCookie(name: string): string | null {
  const match = document.cookie.match(new RegExp(`(?:^|; )${name}=([^;]*)`));
  return match ? decodeURIComponent(match[1]) : null;
}

async function unaryCall<Req extends object, Res>(service: string, method: string, request: Req): Promise<Res> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    'Connect-Protocol-Version': '1',
  };
  const csrf = readCookie('csrf_token');
  if (csrf) headers['X-CSRF-Token'] = csrf;

  const response = await fetch(`/api/${service}/${method}`, {
    method: 'POST',
    credentials: 'include',
    headers,
    body: JSON.stringify(request),
  });

  const body = await response.json();
  if (!response.ok) {
    throw new ConnectError(body.message ?? 'request failed', body.code ?? 'unknown');
  }
  return body as Res;
}

export type GetOwnerSummaryResponse = {
  liveBirdCount: string;
  henDayProductionPct: string;
  eggsCollectedMtd: string;
  eggRevenueMtd: string;
  feedCostMtd: string;
  mortalityRatePct: string;
  netMarginPct: string;
  pendingApprovalsCount: number;
};

export function getOwnerSummary(): Promise<GetOwnerSummaryResponse> {
  return unaryCall('farm.v1.DashboardService', 'GetOwnerSummary', {});
}

export function checkHealth(): Promise<{ status: string }> {
  return unaryCall('farm.v1.HealthService', 'Check', {});
}

export type Identity = {
  userId: string;
  displayName: string;
  tenantId: string;
  tenantName: string;
  permissions: string[];
  roles: string[];
};

export type MeResponse = { authenticated: false } | ({ authenticated: true } & Identity);

export function login(email: string, password: string): Promise<Identity> {
  return unaryCall('farm.v1.AuthService', 'Login', { email, password });
}

export function logout(): Promise<void> {
  return unaryCall('farm.v1.AuthService', 'Logout', {});
}

export function me(): Promise<MeResponse> {
  return unaryCall('farm.v1.AuthService', 'Me', {});
}
