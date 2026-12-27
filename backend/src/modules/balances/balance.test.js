import { describe, expect, it } from 'vitest';
import { computeShares } from '../expenses/split.js';
import { planSettlements } from '../settlements/plan.js';
import { computeBalances, totalSpent } from './balance.js';

const MEMBERS = ['Kshitiz', 'Sagar', 'Rahul', 'Aman', 'Mohit'];

const equalAcross = (paidBy, amount, members = MEMBERS) => ({
  paidBy,
  amount,
  participants: computeShares({
    method: 'equal',
    amount,
    participants: members.map((userId) => ({ userId })),
  }),
});

/** The reference trip from the wireframe, as used in BACKEND_AGENT_PROMPT.md §8. */
const manaliExpenses = () => [
  equalAcross('Kshitiz', 500000),
  equalAcross('Sagar', 60000),
  equalAcross('Rahul', 120000),
  equalAcross('Aman', 250000),
  equalAcross('Sagar', 50000),
];

describe('computeBalances', () => {
  it('reproduces the reference trip exactly', () => {
    const balances = computeBalances({
      memberIds: MEMBERS,
      expenses: manaliExpenses(),
      settlements: [],
    });

    expect(balances).toEqual([
      { userId: 'Kshitiz', paid: 500000, share: 196000, net: 304000 },
      { userId: 'Sagar', paid: 110000, share: 196000, net: -86000 },
      { userId: 'Rahul', paid: 120000, share: 196000, net: -76000 },
      { userId: 'Aman', paid: 250000, share: 196000, net: 54000 },
      { userId: 'Mohit', paid: 0, share: 196000, net: -196000 },
    ]);
    expect(totalSpent(manaliExpenses())).toBe(980000);
  });

  it('moves a repayment from the payer to the receiver', () => {
    const balances = computeBalances({
      memberIds: MEMBERS,
      expenses: manaliExpenses(),
      settlements: [{ from: 'Mohit', to: 'Kshitiz', amount: 196000 }],
    });

    expect(balances.find((row) => row.userId === 'Mohit').net).toBe(0);
    expect(balances.find((row) => row.userId === 'Kshitiz').net).toBe(108000);
  });

  it('keeps a member who left, with their figures', () => {
    const balances = computeBalances({
      memberIds: MEMBERS,
      expenses: [equalAcross('Mohit', 50000)],
      settlements: [],
    });

    expect(balances.find((row) => row.userId === 'Mohit')).toEqual({
      userId: 'Mohit',
      paid: 50000,
      share: 10000,
      net: 40000,
    });
  });

  it('is all zeros for a trip with nothing in it', () => {
    const balances = computeBalances({ memberIds: MEMBERS, expenses: [], settlements: [] });

    expect(balances.every((row) => row.net === 0 && row.paid === 0 && row.share === 0)).toBe(true);
  });
});

describe('planSettlements', () => {
  it('produces the documented plan, in the documented order', () => {
    const balances = computeBalances({
      memberIds: MEMBERS,
      expenses: manaliExpenses(),
      settlements: [],
    });

    expect(planSettlements(balances)).toEqual([
      { from: 'Mohit', to: 'Kshitiz', amount: 196000 },
      { from: 'Sagar', to: 'Kshitiz', amount: 86000 },
      { from: 'Rahul', to: 'Kshitiz', amount: 22000 },
      { from: 'Rahul', to: 'Aman', amount: 54000 },
    ]);
  });

  it('is empty when nobody owes anything', () => {
    expect(
      planSettlements([
        { userId: 'a', net: 0 },
        { userId: 'b', net: 0 },
      ]),
    ).toEqual([]);
  });

  it('breaks ties on equal amounts by user id, so the order is reproducible', () => {
    const plan = planSettlements([
      { userId: 'zoe', net: 100 },
      { userId: 'adam', net: 100 },
      { userId: 'yara', net: -100 },
      { userId: 'ben', net: -100 },
    ]);

    expect(plan).toEqual([
      { from: 'ben', to: 'adam', amount: 100 },
      { from: 'yara', to: 'zoe', amount: 100 },
    ]);
  });
});

/** PLAN.md §6 invariants 2 and 3, over many random trips. */
describe('invariants over random trips', () => {
  const pseudoRandom = (seed) => {
    let state = seed;
    return (max) => {
      state = (state * 1103515245 + 12345) % 2147483648;
      return state % max;
    };
  };

  const randomTrip = (next) => {
    const memberCount = next(7) + 2;
    const memberIds = Array.from({ length: memberCount }, (_, index) => `member-${index}`);

    const expenses = Array.from({ length: next(8) + 1 }, () => {
      const amount = next(2_000_000) + 1;
      const inSplit = memberIds.filter(() => next(4) > 0);
      const participants = inSplit.length > 0 ? inSplit : [memberIds[0]];

      return {
        paidBy: memberIds[next(memberCount)],
        amount,
        participants: computeShares({
          method: 'equal',
          amount,
          participants: participants.map((userId) => ({ userId })),
        }),
      };
    });

    const settlements = Array.from({ length: next(3) }, () => ({
      from: memberIds[next(memberCount)],
      to: memberIds[next(memberCount)],
      amount: next(100_000),
    }));

    return { memberIds, expenses, settlements };
  };

  it('always has every net adding up to exactly 0', () => {
    const next = pseudoRandom(17);

    for (let round = 0; round < 2000; round += 1) {
      const balances = computeBalances(randomTrip(next));

      expect(balances.reduce((total, row) => total + row.net, 0)).toBe(0);
    }
  });

  it('always leaves everyone at 0 once the suggested repayments are made', () => {
    const next = pseudoRandom(23);

    for (let round = 0; round < 2000; round += 1) {
      const trip = randomTrip(next);
      const balances = computeBalances(trip);
      const plan = planSettlements(balances);

      const after = computeBalances({
        ...trip,
        settlements: [...trip.settlements, ...plan],
      });

      expect(after.every((row) => row.net === 0)).toBe(true);
      expect(plan.length).toBeLessThanOrEqual(trip.memberIds.length - 1);
    }
  });
});
