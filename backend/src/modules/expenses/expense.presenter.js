import { presentAttachmentRef } from '../attachments/attachment.presenter.js';

const person = (usersById, id) => ({
  id: id.toString(),
  name: usersById.get(String(id))?.name ?? null,
});

/**
 * The single expense shape in API.md §3.5, used by create, get, edit, the
 * timeline and a trip's latest expenses, so every screen reads the same fields.
 */
export const presentExpense = (expense, { usersById, attachmentsById }) => ({
  id: expense._id.toString(),
  tripId: expense.tripId.toString(),
  clientId: expense.clientId,
  description: expense.description,
  amount: expense.amount,
  currency: expense.currency,
  category: expense.category,
  paymentMethod: expense.paymentMethod,
  paidBy: person(usersById, expense.paidBy),
  addedBy: person(usersById, expense.addedBy),
  status: expense.status,
  isEdited: expense.isEdited,
  version: expense.version,
  attachments: expense.attachmentIds
    .map((id) => attachmentsById.get(String(id)))
    .filter(Boolean)
    .map(presentAttachmentRef),
  location: {
    source: expense.location.source,
    latitude: expense.location.latitude ?? null,
    longitude: expense.location.longitude ?? null,
    accuracyM: expense.location.accuracyM ?? null,
    address: expense.location.address ?? null,
  },
  split: {
    method: expense.split.method,
    participants: expense.split.participants.map((participant) => ({
      userId: participant.userId.toString(),
      name: usersById.get(String(participant.userId))?.name ?? null,
      share: participant.share,
    })),
  },
  recordedAt: expense.recordedAt.toISOString(),
  serverCreatedAt: expense.serverCreatedAt.toISOString(),
  deletedAt: expense.deletedAt ? expense.deletedAt.toISOString() : null,
});
