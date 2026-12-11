export function assignmentParts(assignment: string): string[] {
  return assignment.split(' · ').map((part) => part.trim()).filter(Boolean);
}
