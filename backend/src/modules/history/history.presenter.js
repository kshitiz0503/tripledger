/**
 * One change, as API.md §3.5 shows it, plus the `comment` the app needs for
 * comments and for the text on a confirmation or dispute.
 */
export const presentHistoryEntry = (entry, usersById) => ({
  id: entry._id.toString(),
  action: entry.action,
  actor: {
    id: entry.actorId.toString(),
    name: usersById.get(String(entry.actorId))?.name ?? null,
  },
  changes: entry.changes.map((change) => ({
    field: change.field,
    from: change.from ?? null,
    to: change.to ?? null,
  })),
  reason: entry.reason ?? null,
  comment: entry.comment ?? null,
  createdAt: entry.createdAt.toISOString(),
});
