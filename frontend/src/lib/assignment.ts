import type { AssignedFacility } from './api';

// Derived from the real facility assignments returned by Login/Me
// (Identity.assignedFacilities). EMPTY means unrestricted tenant-wide scope --
// there is then no single "my shed" to name, so callers show a neutral
// fallback rather than inventing one.

/** Distinct farm names, in assignment order. */
export function assignedFarmNames(facilities: AssignedFacility[]): string[] {
  return [...new Set(facilities.map((f) => f.farmName))];
}

/** Facility names, in assignment order. */
export function assignedFacilityNames(facilities: AssignedFacility[]): string[] {
  return facilities.map((f) => f.facilityName);
}

/** The first assignment (the default target for single-shed entry forms), if any. */
export function primaryAssignment(facilities: AssignedFacility[]): AssignedFacility | null {
  return facilities[0] ?? null;
}

/** True when the entry's farm/shed pair matches any assigned facility. */
export function isAssigned(facilities: AssignedFacility[], farm: string, shed: string): boolean {
  return facilities.some((f) => f.farmName === farm && f.facilityName === shed);
}
