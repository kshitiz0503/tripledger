import mongoose from 'mongoose';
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

/** Endpoint 38. A comment changes nothing on the expense, only its record. */
export const addComment = async ({ expenseId, actorId, text }) => {
  const entry = await record({ expenseId, actorId, action: 'commented', comment: text });
  const actor = await userService.findById(actorId);

  return { entry, usersById: new Map([[String(actorId), actor]]) };
};

export const countForExpenses = (expenseIds) =>
  ExpenseHistory.countDocuments({ expenseId: mongoose.trusted({ $in: expenseIds }) });
