import mongoose from 'mongoose';
import { withTransaction } from '../../shared/transaction.js';
import * as memberService from '../members/member.service.js';
import { expenseCommentedMessage } from '../notifications/messages.js';
import * as notificationService from '../notifications/notification.service.js';
import * as userService from '../users/user.service.js';
import { ExpenseHistory } from './history.model.js';

/**
 * Always called with the session of the change it records, so a change can never
 * exist without its history entry (PLAN.md §5). There is deliberately no update
 * or delete counterpart.
 */
export const record = async ({
  expenseId,
  actorId,
  action,
  changes = [],
  reason = null,
  comment = null,
  session,
}) => {
  const [entry] = await ExpenseHistory.create(
    [{ expenseId, actorId, action, changes, reason, comment }],
    { session },
  );
  return entry;
};

/** Endpoint 39, newest first, with the names behind the actor ids. */
export const listForExpense = async ({ expenseId }) => {
  const entries = await ExpenseHistory.find({ expenseId }).sort({ createdAt: -1, _id: -1 });
  if (entries.length === 0) return { entries, usersById: new Map() };

  const users = await userService.findManyByIds([
    ...new Set(entries.map((entry) => String(entry.actorId))),
  ]);

  return { entries, usersById: new Map(users.map((user) => [String(user._id), user])) };
};

/** Everyone who has already commented, so a conversation keeps its thread. */
const earlierCommenters = async (expenseId) =>
  ExpenseHistory.distinct('actorId', { expenseId, action: 'commented' });

/**
 * Endpoint 38. A comment changes nothing on the expense, only its record, so
 * there is no version bump — but the comment and its notifications are still
 * written together.
 */
export const addComment = async ({ expense, trip, actorId, text }) => {
  const [actor, members, commenters] = await Promise.all([
    userService.findById(actorId),
    memberService.listMembers({ tripId: expense.tripId }),
    earlierCommenters(expense._id),
  ]);

  let pending = [];

  const entry = await withTransaction(async (session) => {
    const created = await record({
      expenseId: expense._id,
      actorId,
      action: 'commented',
      comment: text,
      session,
    });

    const message = expenseCommentedMessage({
      actorName: actor.name,
      description: expense.description,
    });

    pending = await notificationService.notify({
      entries: [expense.addedBy, expense.paidBy, ...commenters].map((recipient) => ({
        userId: recipient,
        type: 'expense_commented',
        data: {
          description: expense.description,
          amount: expense.amount,
          currency: expense.currency,
          isPayer: String(recipient) === String(expense.paidBy),
        },
        message,
      })),
      actor: { id: actorId, name: actor.name },
      trip,
      members,
      expenseId: expense._id,
      session,
    });

    return created;
  });

  await notificationService.deliverAll(pending);

  return { entry, usersById: new Map([[String(actorId), actor]]) };
};

export const countForExpenses = (expenseIds) =>
  ExpenseHistory.countDocuments({ expenseId: mongoose.trusted({ $in: expenseIds }) });
