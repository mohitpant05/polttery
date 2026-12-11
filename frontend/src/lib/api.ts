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

async function unaryCall<Req extends object, Res>(service: string, method: string, request: Req): Promise<Res> {
  const response = await fetch(`/api/${service}/${method}`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Connect-Protocol-Version': '1',
    },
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

export function getOwnerSummary(tenantId: string): Promise<GetOwnerSummaryResponse> {
  return unaryCall('farm.v1.DashboardService', 'GetOwnerSummary', { tenantId });
}

export function checkHealth(): Promise<{ status: string }> {
  return unaryCall('farm.v1.HealthService', 'Check', {});
}
