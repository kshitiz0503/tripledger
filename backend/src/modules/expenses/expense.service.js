import mongoose from 'mongoose';
import { ApiError } from '../../shared/ApiError.js';
import { pageMeta, paginate } from '../../shared/paginate.js';
import { withTransaction } from '../../shared/transaction.js';
import { zonedDayRange } from '../../shared/timezone.js';
import * as attachmentService from '../attachments/attachment.service.js';
import * as historyService from '../history/history.service.js';
import * as memberService from '../members/member.service.js';
import * as userService from '../users/user.service.js';
import { Expense } from './expense.model.js';
import { computeShares, recalculateShares } from './split.js';

/**
 * API.md §3.5 rule 6: the payer recording their own payment needs no
 * confirmation. Otherwise the trip decides whether anyone is asked at all.
 */
const statusFor = ({ paidBy, actorId, requirePayerConfirmation }) => {
  if (String(paidBy) === String(actorId)) return 'confirmed';
  return requirePayerConfirmation ? 'pending' : 'recorded';
};

/**
 * Checks only what is given. An edit that changes the payer alone must not have
 * the untouched split checked again, or an expense becomes uneditable as soon as
 * anyone in it leaves the trip.
 */
const assertActiveMembers = async ({ tripId, paidBy, participants }) => {
  if (paidBy === undefined && participants === undefined) return;

  const active = await memberService.listActiveMembers({ tripId });
  const activeIds = new Set(active.map((member) => String(member.userId)));

  if (paidBy !== undefined && !activeIds.has(String(paidBy))) {
    throw ApiError.validation('Check the highlighted fields.', {
      paidBy: 'The payer must be an active member of this trip.',
    });
  }

  const outsider = participants?.find((participant) => !activeIds.has(String(participant.userId)));
  if (outsider) {
    throw ApiError.validation('Check the highlighted fields.', {
      'split.participants': 'Everyone in the split must be an active member of this trip.',
    });
  }
};

const assertCanChange = ({ expense, userId, membership }) => {
  const allowed =
    String(expense.addedBy) === String(userId) ||
    String(expense.paidBy) === String(userId) ||
    membership.role === 'admin';
  if (!allowed) throw ApiError.forbidden();
};

export const findById = (expenseId) => Expense.findById(expenseId);

export const create = async ({ trip, userId, input }) => {
  const currency = input.currency ?? trip.currency;
  if (currency !== trip.currency) {
    throw ApiError.validation('Check the highlighted fields.', {
      currency: `This trip records expenses in ${trip.currency}.`,
    });
  }

  await assertActiveMembers({
    tripId: trip._id,
    paidBy: input.paidBy,
    participants: input.split.participants,
  });

  const participants = computeShares({
    method: input.split.method,
    participants: input.split.participants,
    amount: input.amount,
  });

  const document = {
    tripId: trip._id,
    clientId: input.clientId,
    description: input.description,
    amount: input.amount,
    currency,
    category: input.category,
    paymentMethod: input.paymentMethod,
    paidBy: input.paidBy,
    addedBy: userId,
    status: statusFor({
      paidBy: input.paidBy,
      actorId: userId,
      requirePayerConfirmation: trip.requirePayerConfirmation,
    }),
    attachmentIds: input.attachmentIds,
    location: input.location,
    split: { method: input.split.method, participants },
    recordedAt: input.recordedAt ? new Date(input.recordedAt) : new Date(),
  };

  try {
    return await withTransaction(async (session) => {
      const [expense] = await Expense.create([document], { session });

      await attachmentService.claimForExpense({
        attachmentIds: input.attachmentIds,
        tripId: trip._id,
        userId,
        expenseId: expense._id,
        session,
      });

      await historyService.record({
        expenseId: expense._id,
        actorId: userId,
        action: 'created',
        changes: [
          { field: 'amount', from: null, to: expense.amount },
          { field: 'paidBy', from: null, to: String(expense.paidBy) },
        ],
        session,
      });

      return { expense, isNew: true };
    });
  } catch (error) {
    // The unique index on `addedBy + clientId` is what detects a retry. By the
    // time it fires the winning expense is committed, so it can be read back.
    if (error?.code === 11000) {
      const existing = await Expense.findOne({ addedBy: userId, clientId: input.clientId });
      if (existing) return { expense: existing, isNew: false };
    }
    throw error;
  }
};

// Anchored so a search for `a.*b` cannot turn into a scan of the whole trip.
const escapeRegex = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

const buildFilter = ({ tripId, query }) => {
  const filter = { tripId };

  if (query.deleted === 'only') filter.deletedAt = mongoose.trusted({ $ne: null });
  else if (query.deleted !== 'include') filter.deletedAt = null;

  if (query.paidBy) filter.paidBy = query.paidBy;
  if (query.addedBy) filter.addedBy = query.addedBy;
  if (query.category) filter.category = query.category;
  if (query.paymentMethod) filter.paymentMethod = query.paymentMethod;
  if (query.status) filter.status = query.status;
  if (query.edited !== undefined) filter.isEdited = query.edited;

  if (query.from || query.to) {
    filter.recordedAt = mongoose.trusted(
      zonedDayRange({ from: query.from, to: query.to, timeZone: query.tz }),
    );
  }

  if (query.search) {
    const pattern = escapeRegex(query.search);
    filter.$or = [
      { description: mongoose.trusted({ $regex: pattern, $options: 'i' }) },
      { 'location.address': mongoose.trusted({ $regex: pattern, $options: 'i' }) },
    ];
  }

  return filter;
};

export const listForTrip = async ({ tripId, query }) => {
  const { page, limit, skip } = paginate(query);
  const filter = buildFilter({ tripId, query });

  const [expenses, total] = await Promise.all([
    Expense.find(filter).sort({ recordedAt: -1, _id: -1 }).skip(skip).limit(limit),
    Expense.countDocuments(filter),
  ]);

  return { expenses, meta: pageMeta({ page, limit }, total) };
};

/** Endpoint 11: the user's own trips only, newest first. */
export const listActivityForUser = async ({ userId, query }) => {
  const memberships = await memberService.listMembershipsForUser({ userId });
  const tripIds = memberships.map((membership) => membership.tripId);
  if (tripIds.length === 0) {
    return { expenses: [], meta: pageMeta(paginate(query), 0) };
  }

  const { page, limit, skip } = paginate(query);
  const filter = { tripId: mongoose.trusted({ $in: tripIds }), deletedAt: null };

  const [expenses, total] = await Promise.all([
    Expense.find(filter).sort({ recordedAt: -1, _id: -1 }).skip(skip).limit(limit),
    Expense.countDocuments(filter),
  ]);

  return { expenses, meta: pageMeta({ page, limit }, total) };
};

export const latestForTrip = ({ tripId, limit }) =>
  Expense.find({ tripId, deletedAt: null }).sort({ recordedAt: -1, _id: -1 }).limit(limit);

/** `{ tripId: { expenseCount, totalSpent } }` for endpoints 13 and 14. */
export const statsForTrips = async (tripIds) => {
  const rows = await Expense.aggregate([
    { $match: { tripId: { $in: tripIds }, deletedAt: null } },
    { $group: { _id: '$tripId', expenseCount: { $sum: 1 }, totalSpent: { $sum: '$amount' } } },
  ]);

  return new Map(
    rows.map((row) => [
      String(row._id),
      { expenseCount: row.expenseCount, totalSpent: row.totalSpent },
    ]),
  );
};

export const countForTrip = (tripId) => Expense.countDocuments({ tripId });

/** Non-deleted expenses of a trip, which balances and reports both reduce over. */
export const listLiveForTrip = ({ tripId }) => Expense.find({ tripId, deletedAt: null });

export const countDisputed = ({ tripId }) =>
  Expense.countDocuments({ tripId, deletedAt: null, status: 'disputed' });

/**
 * Every response that shows expenses needs the names behind the ids and the
 * photos behind the attachment ids. Gathered once per response, never per row.
 */
export const hydrate = async (expenses) => {
  if (expenses.length === 0) {
    return { usersById: new Map(), attachmentsById: new Map() };
  }

  const userIds = new Set();
  const attachmentIds = new Set();
  for (const expense of expenses) {
    userIds.add(String(expense.paidBy));
    userIds.add(String(expense.addedBy));
    for (const participant of expense.split.participants) userIds.add(String(participant.userId));
    for (const id of expense.attachmentIds) attachmentIds.add(String(id));
  }

  const [users, attachments] = await Promise.all([
    userService.findManyByIds([...userIds]),
    attachmentService.listByIds([...attachmentIds]),
  ]);

  return {
    usersById: new Map(users.map((user) => [String(user._id), user])),
    attachmentsById: new Map(attachments.map((attachment) => [String(attachment._id), attachment])),
  };
};

const changesBetween = (expense, input) => {
  const changes = [];
  const compare = (field, next, format = (value) => value) => {
    if (next === undefined) return;
    const current = format(expense[field]);
    if (format(next) !== current) changes.push({ field, from: current, to: format(next) });
  };

  compare('description', input.description);
  compare('amount', input.amount);
  compare('category', input.category);
  compare('paymentMethod', input.paymentMethod);
  compare('paidBy', input.paidBy, String);
  compare('recordedAt', input.recordedAt, (value) => new Date(value).toISOString());

  if (input.attachmentIds) {
    const from = expense.attachmentIds.map(String);
    const to = input.attachmentIds.map(String);
    if (from.join(',') !== to.join(',')) changes.push({ field: 'attachmentIds', from, to });
  }

  if (input.split) {
    changes.push({
      field: 'split',
      from: expense.split.method,
      to: input.split.method,
    });
  }

  return changes;
};

export const update = async ({ expense, trip, membership, userId, input }) => {
  assertCanChange({ expense, userId, membership });

  if (expense.deletedAt) throw ApiError.conflict('That expense was deleted.');
  if (expense.version !== input.version) {
    throw ApiError.conflict('Someone else changed this expense. Open it again and retry.');
  }

  const amountChanged = input.amount !== undefined && input.amount !== expense.amount;
  const payerChanged =
    input.paidBy !== undefined && String(input.paidBy) !== String(expense.paidBy);

  if ((amountChanged || payerChanged) && !input.reason) throw ApiError.reasonRequired();

  const amount = input.amount ?? expense.amount;
  const paidBy = input.paidBy ?? expense.paidBy;

  await assertActiveMembers({
    tripId: trip._id,
    paidBy: payerChanged ? paidBy : undefined,
    participants: input.split?.participants,
  });

  let split = { method: expense.split.method, participants: expense.split.participants };
  if (input.split) {
    split = {
      method: input.split.method,
      participants: computeShares({
        method: input.split.method,
        participants: input.split.participants,
        amount,
      }),
    };
  } else if (amountChanged) {
    split = {
      method: expense.split.method,
      participants: recalculateShares({
        method: expense.split.method,
        participants: expense.split.participants,
        previousAmount: expense.amount,
        amount,
      }),
    };
  }

  const changes = changesBetween(expense, input);

  // Status is worked out again against the person editing, not the recorder.
  const status =
    amountChanged || payerChanged
      ? statusFor({
          paidBy,
          actorId: userId,
          requirePayerConfirmation: trip.requirePayerConfirmation,
        })
      : expense.status;

  const patch = {
    ...(input.description !== undefined && { description: input.description }),
    ...(input.category !== undefined && { category: input.category }),
    ...(input.paymentMethod !== undefined && { paymentMethod: input.paymentMethod }),
    ...(input.location !== undefined && { location: input.location }),
    ...(input.recordedAt !== undefined && { recordedAt: new Date(input.recordedAt) }),
    ...(input.attachmentIds !== undefined && { attachmentIds: input.attachmentIds }),
    amount,
    paidBy,
    split,
    status,
    isEdited: true,
    version: expense.version + 1,
  };

  return withTransaction(async (session) => {
    if (input.attachmentIds) {
      await attachmentService.claimForExpense({
        attachmentIds: input.attachmentIds,
        tripId: trip._id,
        userId,
        expenseId: expense._id,
        session,
      });
    }

    // Guarding on the version makes the read-check-write above atomic: a second
    // editor that slipped in between matches nothing and gets the same 409.
    const saved = await Expense.findOneAndUpdate(
      { _id: expense._id, version: expense.version },
      { $set: patch },
      { returnDocument: 'after', session },
    );
    if (!saved) {
      throw ApiError.conflict('Someone else changed this expense. Open it again and retry.');
    }

    if (changes.length > 0) {
      await historyService.record({
        expenseId: expense._id,
        actorId: userId,
        action: 'edited',
        changes,
        reason: input.reason ?? null,
        session,
      });
    }

    return saved;
  });
};

/**
 * Endpoint 36. The payer alone decides, and only from `pending` or `disputed`:
 * confirming anything else would be meaningless. The status is moved with the
 * old one in the filter, so two taps cannot both succeed.
 */
export const confirm = async ({ expense, userId, comment }) => {
  if (String(expense.paidBy) !== String(userId)) throw ApiError.forbidden();
  if (expense.deletedAt) throw ApiError.conflict('That expense was deleted.');
  if (!['pending', 'disputed'].includes(expense.status)) {
    throw ApiError.conflict('Only a pending or disputed expense can be confirmed.');
  }

  return withTransaction(async (session) => {
    const saved = await Expense.findOneAndUpdate(
      { _id: expense._id, status: expense.status, deletedAt: null },
      { $set: { status: 'confirmed' }, $inc: { version: 1 } },
      { returnDocument: 'after', session },
    );
    if (!saved) throw ApiError.conflict('That expense has just changed. Open it again.');

    await historyService.record({
      expenseId: expense._id,
      actorId: userId,
      action: 'confirmed',
      comment: comment ?? null,
      session,
    });

    return saved;
  });
};

/**
 * Endpoint 37. The payer, anyone in the split, or an admin may dispute. The
 * expense still counts in balances until it is edited or deleted, so only the
 * status moves.
 */
export const dispute = async ({ expense, membership, userId, reason, comment }) => {
  const inSplit = expense.split.participants.some(
    (participant) => String(participant.userId) === String(userId),
  );
  const allowed =
    String(expense.paidBy) === String(userId) || inSplit || membership.role === 'admin';
  if (!allowed) throw ApiError.forbidden();

  if (expense.deletedAt) throw ApiError.conflict('That expense was deleted.');
  if (expense.status === 'disputed') throw ApiError.conflict('That expense is already disputed.');

  return withTransaction(async (session) => {
    const saved = await Expense.findOneAndUpdate(
      { _id: expense._id, status: expense.status, deletedAt: null },
      { $set: { status: 'disputed' }, $inc: { version: 1 } },
      { returnDocument: 'after', session },
    );
    if (!saved) throw ApiError.conflict('That expense has just changed. Open it again.');

    await historyService.record({
      expenseId: expense._id,
      actorId: userId,
      action: 'disputed',
      reason,
      comment: comment ?? null,
      session,
    });

    return saved;
  });
};

export const softDelete = async ({ expense, membership, userId, reason }) => {
  assertCanChange({ expense, userId, membership });
  if (expense.deletedAt) throw ApiError.conflict('That expense was already deleted.');

  await withTransaction(async (session) => {
    const saved = await Expense.findOneAndUpdate(
      { _id: expense._id, version: expense.version },
      { $set: { deletedAt: new Date(), version: expense.version + 1 } },
      { returnDocument: 'after', session },
    );
    if (!saved) {
      throw ApiError.conflict('Someone else changed this expense. Open it again and retry.');
    }

    await historyService.record({
      expenseId: expense._id,
      actorId: userId,
      action: 'deleted',
      reason,
      session,
    });
  });
};
