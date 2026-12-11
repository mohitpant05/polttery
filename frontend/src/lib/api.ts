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

export type AssignedFacility = {
  facilityId: string;
  facilityName: string;
  farmId: string;
  farmName: string;
};

export type Identity = {
  userId: string;
  displayName: string;
  tenantId: string;
  tenantName: string;
  permissions: string[];
  roles: string[];
  /**
   * Facilities this user is assigned to. EMPTY means unrestricted tenant-wide
   * scope (the owner/admin case), never "assigned to nothing".
   */
  assignedFacilities: AssignedFacility[];
};

export type MeResponse = { authenticated: false } | ({ authenticated: true } & Identity);

// protobuf-JSON omits empty repeated fields, so the wire shape has them
// optional; normalise once here so the rest of the app can rely on arrays.
type IdentityWire = Omit<Identity, 'permissions' | 'roles' | 'assignedFacilities'> & {
  permissions?: string[];
  roles?: string[];
  assignedFacilities?: AssignedFacility[];
};

function normaliseIdentity(wire: IdentityWire): Identity {
  return {
    ...wire,
    permissions: wire.permissions ?? [],
    roles: wire.roles ?? [],
    assignedFacilities: wire.assignedFacilities ?? [],
  };
}

export async function login(email: string, password: string): Promise<Identity> {
  return normaliseIdentity(await unaryCall<object, IdentityWire>('farm.v1.AuthService', 'Login', { email, password }));
}

export function logout(): Promise<void> {
  return unaryCall('farm.v1.AuthService', 'Logout', {});
}

export async function me(): Promise<MeResponse> {
  const res = await unaryCall<object, { authenticated?: boolean } & Partial<IdentityWire>>('farm.v1.AuthService', 'Me', {});
  if (!res.authenticated) return { authenticated: false };
  return { authenticated: true, ...normaliseIdentity(res as IdentityWire) };
}

// ---------------------------------------------------------------------------
// Farms and facilities (FarmsService)
// ---------------------------------------------------------------------------

const FARMS = 'farm.v1.FarmsService';
const BATCHES = 'farm.v1.BatchesService';

export const FACILITY_TYPES = ['layer_shed', 'brooder_shed', 'rearing_shed', 'hatchery', 'godown', 'other'] as const;
export type FacilityType = (typeof FACILITY_TYPES)[number];

export type Farm = { id: string; name: string; legalEntityId: string };
export type Facility = { id: string; farmId: string; facilityType: FacilityType; name: string };

type FarmWire = { id: string; name: string; legalEntityId?: string };

function normaliseFarm(f: FarmWire): Farm {
  return { id: f.id, name: f.name, legalEntityId: f.legalEntityId ?? '' };
}

export async function listFarms(): Promise<Farm[]> {
  const res = await unaryCall<object, { farms?: FarmWire[] }>(FARMS, 'ListFarms', {});
  return (res.farms ?? []).map(normaliseFarm);
}

export async function createFarm(name: string, legalEntityId?: string): Promise<Farm> {
  const res = await unaryCall<object, { farm: FarmWire }>(FARMS, 'CreateFarm', {
    name,
    ...(legalEntityId ? { legalEntityId } : {}),
  });
  return normaliseFarm(res.farm);
}

export async function listFacilities(farmId?: string): Promise<Facility[]> {
  const res = await unaryCall<object, { facilities?: Facility[] }>(FARMS, 'ListFacilities', farmId ? { farmId } : {});
  return res.facilities ?? [];
}

export async function createFacility(farmId: string, facilityType: FacilityType, name: string): Promise<Facility> {
  const res = await unaryCall<object, { facility: Facility }>(FARMS, 'CreateFacility', { farmId, facilityType, name });
  return res.facility;
}

// ---------------------------------------------------------------------------
// Batches (BatchesService)
// ---------------------------------------------------------------------------

export const BATCH_SOURCE_TYPES = ['external_supplier', 'own_rearing'] as const;
export type BatchSourceType = (typeof BATCH_SOURCE_TYPES)[number];

/** int64 counts arrive as decimal strings: format them for display, never do float math on them. */
export type BatchFacilityCount = { facilityId: string; facilityName: string; liveCount: string };
export type BatchSummary = {
  id: string;
  code: string;
  status: 'active' | 'closed';
  totalLiveCount: string;
  byFacility: BatchFacilityCount[];
};

type BatchFacilityCountWire = { facilityId: string; facilityName: string; liveCount?: string };
type BatchSummaryWire = {
  id: string;
  code: string;
  status: BatchSummary['status'];
  totalLiveCount?: string; // omitted when zero
  byFacility?: BatchFacilityCountWire[];
};

function normaliseBatch(b: BatchSummaryWire): BatchSummary {
  return {
    id: b.id,
    code: b.code,
    status: b.status,
    totalLiveCount: b.totalLiveCount ?? '0',
    byFacility: (b.byFacility ?? []).map((f) => ({ ...f, liveCount: f.liveCount ?? '0' })),
  };
}

export async function listBatches(): Promise<BatchSummary[]> {
  const res = await unaryCall<object, { batches?: BatchSummaryWire[] }>(BATCHES, 'ListBatches', {});
  return (res.batches ?? []).map(normaliseBatch);
}

/** `quantity` is a base-10 integer string; it is sent as-is so large counts never pass through a float. */
export async function createBatch(
  code: string,
  sourceType: BatchSourceType,
  facilityId: string,
  quantity: string,
): Promise<BatchSummary> {
  const res = await unaryCall<object, { batch: BatchSummaryWire }>(BATCHES, 'CreateBatch', {
    code,
    sourceType,
    facilityId,
    quantity,
  });
  return normaliseBatch(res.batch);
}

export async function requestBatchTransfer(
  batchId: string,
  fromFacilityId: string,
  toFacilityId: string,
  quantity: string,
): Promise<string> {
  const res = await unaryCall<object, { transferId: string }>(BATCHES, 'RequestBatchTransfer', {
    batchId,
    fromFacilityId,
    toFacilityId,
    quantity,
  });
  return res.transferId;
}

export async function receiveBatchTransfer(transferId: string): Promise<void> {
  await unaryCall(BATCHES, 'ReceiveBatchTransfer', { transferId });
}

export async function closeBatch(batchId: string): Promise<void> {
  await unaryCall(BATCHES, 'CloseBatch', { batchId });
}

export type PendingTransfer = {
  id: string;
  batchId: string;
  batchCode: string;
  fromFacilityId: string;
  fromFacilityName: string;
  toFacilityId: string;
  toFacilityName: string;
  quantity: string;
  requestedByName: string;
  /** RFC3339 */
  requestedAt: string;
};

export async function listPendingTransfers(): Promise<PendingTransfer[]> {
  const res = await unaryCall<object, { transfers?: PendingTransfer[] }>(BATCHES, 'ListPendingTransfers', {});
  return res.transfers ?? [];
}

// ---------------------------------------------------------------------------
// Eggs (EggsService) — Phase 3
// ---------------------------------------------------------------------------

const EGGS = 'farm.v1.EggsService';

export type EggGrade = {
  id: string;
  code: string;
  name: string;
  sortOrder: number;
  isActive: boolean;
};

type EggGradeWire = {
  id: string;
  code: string;
  name: string;
  sortOrder?: number;
  isActive?: boolean;
};

function normaliseGrade(g: EggGradeWire): EggGrade {
  return { ...g, sortOrder: g.sortOrder ?? 0, isActive: g.isActive ?? true };
}

export async function listEggGrades(): Promise<EggGrade[]> {
  const res = await unaryCall<object, { grades?: EggGradeWire[] }>(EGGS, 'ListEggGrades', {});
  return (res.grades ?? []).map(normaliseGrade);
}

export type CollectEggsLine = { gradeId: string; quantity: string; weightGrams?: string };
export type CollectEggsRejection = { quantity: string; reason: string };

export async function collectEggs(
  facilityId: string,
  batchId: string,
  lines: CollectEggsLine[],
  rejections: CollectEggsRejection[],
  notes: string,
  idempotencyKey: string,
): Promise<string> {
  const res = await unaryCall<object, { sessionId: string }>(EGGS, 'CollectEggs', {
    facilityId,
    batchId,
    lines,
    rejections: rejections.length > 0 ? rejections : undefined,
    notes: notes || undefined,
    idempotencyKey: idempotencyKey || undefined,
  });
  return res.sessionId;
}

export type EggCollectionLine = { gradeId: string; gradeName: string; quantity: string; weightGrams: string };
export type EggRejection = { quantity: string; reason: string };

export type EggCollectionSession = {
  id: string;
  facilityId: string;
  facilityName: string;
  batchId: string;
  batchCode: string;
  collectedAt: string;
  collectedByName: string;
  lines: EggCollectionLine[];
  rejections: EggRejection[];
  notes: string;
};

type EggCollectionSessionWire = Omit<EggCollectionSession, 'lines' | 'rejections'> & {
  lines?: EggCollectionLine[];
  rejections?: EggRejection[];
};

export async function listEggCollections(facilityId?: string, batchId?: string): Promise<EggCollectionSession[]> {
  const req: Record<string, string> = {};
  if (facilityId) req.facilityId = facilityId;
  if (batchId) req.batchId = batchId;
  const res = await unaryCall<object, { sessions?: EggCollectionSessionWire[] }>(EGGS, 'ListEggCollections', req);
  return (res.sessions ?? []).map((s) => ({ ...s, lines: s.lines ?? [], rejections: s.rejections ?? [] }));
}

export type EggStockEntry = {
  gradeId: string;
  gradeName: string;
  facilityId: string;
  facilityName: string;
  quantity: string;
};

type EggStockEntryWire = Omit<EggStockEntry, 'quantity'> & { quantity?: string };

export async function getEggStock(facilityId?: string): Promise<EggStockEntry[]> {
  const req: Record<string, string> = {};
  if (facilityId) req.facilityId = facilityId;
  const res = await unaryCall<object, { entries?: EggStockEntryWire[] }>(EGGS, 'GetEggStock', req);
  return (res.entries ?? []).map((e) => ({ ...e, quantity: e.quantity ?? '0' }));
}

export async function requestEggTransfer(
  fromFacilityId: string,
  toFacilityId: string,
  gradeId: string,
  quantity: string,
  idempotencyKey?: string,
): Promise<string> {
  const res = await unaryCall<object, { transferId: string }>(EGGS, 'RequestEggTransfer', {
    fromFacilityId,
    toFacilityId,
    gradeId,
    quantity,
    idempotencyKey: idempotencyKey || undefined,
  });
  return res.transferId;
}

export async function receiveEggTransfer(transferId: string): Promise<void> {
  await unaryCall(EGGS, 'ReceiveEggTransfer', { transferId });
}

export type PendingEggTransfer = {
  id: string;
  fromFacilityId: string;
  fromFacilityName: string;
  toFacilityId: string;
  toFacilityName: string;
  gradeId: string;
  gradeName: string;
  quantity: string;
  requestedByName: string;
  requestedAt: string;
};

export async function listPendingEggTransfers(): Promise<PendingEggTransfer[]> {
  const res = await unaryCall<object, { transfers?: PendingEggTransfer[] }>(EGGS, 'ListPendingEggTransfers', {});
  return res.transfers ?? [];
}

export type SellEggsLine = { gradeId: string; quantity: string; unitPrice: string };

export async function sellEggs(
  facilityId: string,
  lines: SellEggsLine[],
  customerName: string,
  notes: string,
  idempotencyKey?: string,
): Promise<string> {
  const res = await unaryCall<object, { saleId: string }>(EGGS, 'SellEggs', {
    facilityId,
    lines,
    customerName: customerName || undefined,
    notes: notes || undefined,
    idempotencyKey: idempotencyKey || undefined,
  });
  return res.saleId;
}

export type EggSaleLine = { gradeId: string; gradeName: string; quantity: string; unitPrice: string };

export type EggSale = {
  id: string;
  facilityId: string;
  facilityName: string;
  soldAt: string;
  soldByName: string;
  customerName: string;
  lines: EggSaleLine[];
  notes: string;
};

type EggSaleWire = Omit<EggSale, 'lines'> & { lines?: EggSaleLine[] };

export async function listEggSales(facilityId?: string): Promise<EggSale[]> {
  const req: Record<string, string> = {};
  if (facilityId) req.facilityId = facilityId;
  const res = await unaryCall<object, { sales?: EggSaleWire[] }>(EGGS, 'ListEggSales', req);
  return (res.sales ?? []).map((s) => ({ ...s, lines: s.lines ?? [] }));
}

// ---------------------------------------------------------------------------
// Feed & Health (FeedHealthService) — Phase 4
// ---------------------------------------------------------------------------

const FEED_HEALTH = 'farm.v1.FeedHealthService';

export type MortalityRecord = {
  id: string;
  batchId: string;
  batchCode: string;
  facilityId: string;
  facilityName: string;
  quantity: string;
  cause: string;
  recordedDate: string;
  submittedByName: string;
  submittedAt: string;
  status: 'submitted' | 'approved' | 'rejected';
  reviewedByName: string;
  reviewedAt: string;
  reviewReason: string;
};

type MortalityWire = Partial<MortalityRecord> & { id: string; status: string };

function normaliseMortality(m: MortalityWire): MortalityRecord {
  return {
    id: m.id, batchId: m.batchId ?? '', batchCode: m.batchCode ?? '',
    facilityId: m.facilityId ?? '', facilityName: m.facilityName ?? '',
    quantity: String(m.quantity ?? '0'), cause: m.cause ?? '',
    recordedDate: m.recordedDate ?? '', submittedByName: m.submittedByName ?? '',
    submittedAt: m.submittedAt ?? '', status: m.status as MortalityRecord['status'],
    reviewedByName: m.reviewedByName ?? '', reviewedAt: m.reviewedAt ?? '',
    reviewReason: m.reviewReason ?? '',
  };
}

export async function submitMortality(batchId: string, facilityId: string, quantity: string, cause: string): Promise<string> {
  const res = await unaryCall<object, { id: string }>(FEED_HEALTH, 'SubmitMortality', { batchId, facilityId, quantity, cause: cause || undefined });
  return res.id;
}

export async function approveMortality(id: string): Promise<void> {
  await unaryCall(FEED_HEALTH, 'ApproveMortality', { id });
}

export async function rejectMortality(id: string, reason: string): Promise<void> {
  await unaryCall(FEED_HEALTH, 'RejectMortality', { id, reason: reason || undefined });
}

export async function listMortality(facilityId?: string, batchId?: string, status?: string): Promise<MortalityRecord[]> {
  const req: Record<string, string> = {};
  if (facilityId) req.facilityId = facilityId;
  if (batchId) req.batchId = batchId;
  if (status) req.status = status;
  const res = await unaryCall<object, { records?: MortalityWire[] }>(FEED_HEALTH, 'ListMortality', req);
  return (res.records ?? []).map(normaliseMortality);
}

export type SupplierInfo = { id: string; code: string; name: string; isActive: boolean };

export async function listSuppliers(): Promise<SupplierInfo[]> {
  const res = await unaryCall<object, { suppliers?: SupplierInfo[] }>(FEED_HEALTH, 'ListSuppliers', {});
  return res.suppliers ?? [];
}

export async function createSupplier(code: string, name: string, contact?: string, address?: string): Promise<SupplierInfo> {
  const res = await unaryCall<object, { supplier: SupplierInfo }>(FEED_HEALTH, 'CreateSupplier', { code, name, contact, address });
  return res.supplier;
}

export type InventoryItemInfo = { id: string; code: string; name: string; categoryName: string; isActive: boolean };

export async function listInventoryItems(categoryCode?: string): Promise<InventoryItemInfo[]> {
  const req: Record<string, string> = {};
  if (categoryCode) req.categoryCode = categoryCode;
  const res = await unaryCall<object, { items?: InventoryItemInfo[] }>(FEED_HEALTH, 'ListInventoryItems', req);
  return res.items ?? [];
}

export async function issueFeed(fromFacilityId: string, toFacilityId: string, batchId: string, itemId: string, quantity: string, notes?: string): Promise<string> {
  const res = await unaryCall<object, { id: string }>(FEED_HEALTH, 'IssueFeed', {
    fromFacilityId, toFacilityId, batchId: batchId || undefined, itemId, quantity, notes: notes || undefined, idempotencyKey: crypto.randomUUID(),
  });
  return res.id;
}

export async function recordFeedConsumption(facilityId: string, batchId: string, itemId: string, quantity: string, notes?: string): Promise<string> {
  const res = await unaryCall<object, { id: string }>(FEED_HEALTH, 'RecordFeedConsumption', {
    facilityId, batchId: batchId || undefined, itemId, quantity, notes: notes || undefined, idempotencyKey: crypto.randomUUID(),
  });
  return res.id;
}

export async function receiveGoods(supplierId: string, facilityId: string, lines: { itemId: string; quantity: string; unitCost: string; expiryDate?: string }[], notes?: string): Promise<string> {
  const res = await unaryCall<object, { receiptId: string }>(FEED_HEALTH, 'ReceiveGoods', {
    supplierId, facilityId, lines, notes: notes || undefined,
  });
  return res.receiptId;
}
