// Demo-only stand-in for AGENTS.md's user_assignments table: the schema and
// RLS exist (migration 000002) but no API exposes farm/shed assignment yet.
const DEMO_ASSIGNMENT: Record<string, string> = {
  manager: 'Rampur Layer Farm · Greenfield Shed 2',
  supervisor: 'Rampur Layer Farm · Shed 3',
  worker: 'Rampur Layer Farm · Shed 3',
};

export function demoAssignmentFor(roles: string[]): string {
  for (const role of roles) {
    const assignment = DEMO_ASSIGNMENT[role];
    if (assignment) return assignment;
  }
  return 'Unassigned';
}
