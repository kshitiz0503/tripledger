import { formatPaise } from '../../shared/money.js';

/**
 * The sentence each notification shows, as plain functions over plain data. The
 * app can build its own line from the fields on the notification instead; this
 * is the fallback, and what a push driver would send.
 *
 * Where one event reads differently for one recipient — the payer of a new
 * expense, say — that difference is an argument here, never a second
 * notification.
 */
const money = (amount, currency) => formatPaise(amount, currency ?? 'INR');

export const expenseAddedMessage = ({
  actorName,
  description,
  amount,
  currency,
  isPayer,
  needsConfirmation,
}) => {
  const added = `${actorName} added ${description} (${money(amount, currency)}).`;
  if (!isPayer) return added;
  if (needsConfirmation) {
    return `${actorName} recorded ${description} (${money(amount, currency)}) as paid by you. Is this right?`;
  }
  return `${added} It is recorded as paid by you.`;
};

export const expenseEditedMessage = ({ actorName, description, needsConfirmation }) =>
  needsConfirmation
    ? `${actorName} changed ${description}, now recorded as paid by you. Is this right?`
    : `${actorName} changed the amount, the payer or the split on ${description}.`;

export const expenseConfirmedMessage = ({ actorName, description }) =>
  `${actorName} confirmed ${description}.`;

export const expenseDisputedMessage = ({ actorName, description, reason }) =>
  `${actorName} disputed ${description} (${String(reason).replace(/_/g, ' ')}).`;

export const expenseCommentedMessage = ({ actorName, description }) =>
  `${actorName} commented on ${description}.`;

export const expenseDeletedMessage = ({ actorName, description, amount, currency }) =>
  `${actorName} deleted ${description} (${money(amount, currency)}).`;

export const settlementRecordedMessage = ({ actorName, amount, currency }) =>
  `${actorName} recorded a repayment of ${money(amount, currency)}.`;

export const settlementCancelledMessage = ({ actorName, amount, currency }) =>
  `${actorName} cancelled a repayment of ${money(amount, currency)}.`;

export const memberAddedMessage = ({ actorName, tripName }) =>
  `${actorName} added you to ${tripName}.`;

export const memberJoinedMessage = ({ actorName, tripName }) => `${actorName} joined ${tripName}.`;

export const memberLeftMessage = ({ actorName, tripName }) => `${actorName} left ${tripName}.`;

export const memberPromotedMessage = ({ actorName, tripName }) =>
  `${actorName} made you an admin of ${tripName}.`;

export const memberRemovedMessage = ({ actorName, tripName }) =>
  `${actorName} removed you from ${tripName}.`;

export const tripArchivedMessage = ({ actorName, tripName }) =>
  `${actorName} archived ${tripName}.`;
