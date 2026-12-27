import { ApiError } from '../../shared/ApiError.js';
import {
  percentToBasisPoints,
  shareFromBasisPoints,
  sumPaise,
  TOTAL_BASIS_POINTS,
} from '../../shared/money.js';

/**
 * Turns a split request into one integer-paise share per participant, in the
 * order they were submitted. Pure: no database, no async, nothing from modules/.
 *
 * The one invariant every method keeps, exactly and always:
 *   sum(shares) === amount
 */

const equalShares = (participants, amount) => {
  const count = participants.length;
  const base = Math.floor(amount / count);
  // The leftover paise cannot be divided, so they go one each to the people at
  // the front of the submitted list.
  const remainder = amount - base * count;

  return participants.map((participant, index) => ({
    userId: participant.userId,
    share: base + (index < remainder ? 1 : 0),
  }));
};

const amountShares = (participants, amount) => {
  const shares = participants.map((participant) => ({
    userId: participant.userId,
    share: participant.amount,
  }));

  const total = sumPaise(shares.map((entry) => entry.share));
  if (total !== amount) {
    throw ApiError.splitMismatch('The shares must add up to the total.');
  }

  return shares;
};

const percentShares = (participants, amount) => {
  const basisPoints = participants.map((participant) => percentToBasisPoints(participant.percent));

  if (sumPaise(basisPoints) !== TOTAL_BASIS_POINTS) {
    throw ApiError.splitMismatch('The percentages must add up to 100.');
  }

  // Everyone but the last is floored; the last absorbs the rounding difference,
  // which is what keeps the total exact.
  let assigned = 0;
  return participants.map((participant, index) => {
    const last = index === participants.length - 1;
    const share = last ? amount - assigned : shareFromBasisPoints(amount, basisPoints[index]);
    assigned += share;
    return { userId: participant.userId, share };
  });
};

const METHODS = { equal: equalShares, amount: amountShares, percent: percentShares };

export const computeShares = ({ method, participants, amount }) =>
  METHODS[method](participants, amount);

/**
 * `amount * share` can exceed Number.MAX_SAFE_INTEGER at the top of the allowed
 * money range, so the one multiplication that could overflow is done in BigInt.
 * Division truncates, which is floor for the non-negative values money uses.
 */
const scaled = (share, amount, previousAmount) =>
  Number((BigInt(share) * BigInt(amount)) / BigInt(previousAmount));

/**
 * API.md §3.5: when `amount` changes and no new split is sent, equal splits are
 * recalculated and other splits are scaled in proportion, with the last
 * participant taking the difference.
 */
export const recalculateShares = ({ method, participants, previousAmount, amount }) => {
  if (method === 'equal' || previousAmount === 0) {
    return equalShares(participants, amount);
  }

  let assigned = 0;
  return participants.map((participant, index) => {
    const last = index === participants.length - 1;
    const share = last ? amount - assigned : scaled(participant.share, amount, previousAmount);
    assigned += share;
    return { userId: participant.userId, share };
  });
};
