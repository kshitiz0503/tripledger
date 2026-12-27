import * as expenseService from '../expenses/expense.service.js';
import * as memberService from '../members/member.service.js';
import * as settlementService from '../settlements/settlement.service.js';
import { computeBalances, totalSpent } from './balance.js';

/**
 * Balances are calculated, never stored, so they cannot drift from the
 * expenses. This gathers the data and hands it to the plain function in
 * `balance.js`; the modules it reads from are reached through their services.
 */
export const forTrip = async ({ trip }) => {
  const [members, expenses, settlements, disputedCount] = await Promise.all([
    memberService.listMembersWithUsers({ tripId: trip._id }),
    expenseService.listLiveForTrip({ tripId: trip._id }),
    settlementService.listRecorded({ tripId: trip._id }),
    expenseService.countDisputed({ tripId: trip._id }),
  ]);

  const balances = computeBalances({
    memberIds: members.map(({ member }) => String(member.userId)),
    expenses: expenses.map((expense) => ({
      paidBy: expense.paidBy,
      amount: expense.amount,
      participants: expense.split.participants,
    })),
    settlements: settlements.map((settlement) => ({
      from: settlement.from,
      to: settlement.to,
      amount: settlement.amount,
    })),
  });

  return {
    trip,
    members,
    balances,
    expenses,
    totalSpent: totalSpent(expenses),
    disputedCount,
  };
};

export const netForUser = async ({ trip, userId }) => {
  const { balances } = await forTrip({ trip });
  return balances.find((row) => row.userId === String(userId))?.net ?? 0;
};
