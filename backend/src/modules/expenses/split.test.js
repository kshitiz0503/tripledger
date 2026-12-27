import { describe, expect, it } from 'vitest';
import { sumPaise } from '../../shared/money.js';
import { computeShares, recalculateShares } from './split.js';

const ids = (count) =>
  Array.from({ length: count }, (_, index) => `user-${String(index).padStart(2, '0')}`);

const equalOf = (amount, count) =>
  computeShares({
    method: 'equal',
    amount,
    participants: ids(count).map((userId) => ({ userId })),
  });

describe('equal split', () => {
  it('divides evenly when it can', () => {
    expect(equalOf(50000, 5).map((entry) => entry.share)).toEqual([
      10000, 10000, 10000, 10000, 10000,
    ]);
  });

  it('gives the spare paise to the first people in the submitted order', () => {
    expect(equalOf(100, 3).map((entry) => entry.share)).toEqual([34, 33, 33]);
    expect(equalOf(10, 4).map((entry) => entry.share)).toEqual([3, 3, 2, 2]);
  });

  it('keeps the submitted order, not a sorted one', () => {
    const shares = computeShares({
      method: 'equal',
      amount: 100,
      participants: [{ userId: 'zoe' }, { userId: 'adam' }, { userId: 'mia' }],
    });

    expect(shares).toEqual([
      { userId: 'zoe', share: 34 },
      { userId: 'adam', share: 33 },
      { userId: 'mia', share: 33 },
    ]);
  });

  it('handles one participant and the smallest amount', () => {
    expect(equalOf(1, 1)).toEqual([{ userId: 'user-00', share: 1 }]);
    expect(equalOf(1, 3).map((entry) => entry.share)).toEqual([1, 0, 0]);
  });
});

describe('amount split', () => {
  it('accepts shares that add up to the total', () => {
    const shares = computeShares({
      method: 'amount',
      amount: 50000,
      participants: [
        { userId: 'a', amount: 30000 },
        { userId: 'b', amount: 20000 },
      ],
    });

    expect(shares).toEqual([
      { userId: 'a', share: 30000 },
      { userId: 'b', share: 20000 },
    ]);
  });

  it.each([
    ['under', 19999],
    ['over', 20001],
  ])('refuses shares that come %s the total', (_label, second) => {
    expect(() =>
      computeShares({
        method: 'amount',
        amount: 50000,
        participants: [
          { userId: 'a', amount: 30000 },
          { userId: 'b', amount: second },
        ],
      }),
    ).toThrowError(expect.objectContaining({ status: 400, code: 'SPLIT_MISMATCH' }));
  });
});

describe('percent split', () => {
  it('gives the rounding difference to the last participant', () => {
    const shares = computeShares({
      method: 'percent',
      amount: 100,
      participants: [
        { userId: 'a', percent: 33.33 },
        { userId: 'b', percent: 33.33 },
        { userId: 'c', percent: 33.34 },
      ],
    });

    expect(shares.map((entry) => entry.share)).toEqual([33, 33, 34]);
    expect(sumPaise(shares.map((entry) => entry.share))).toBe(100);
  });

  it('works with two decimal places that do not divide cleanly', () => {
    const shares = computeShares({
      method: 'percent',
      amount: 99999,
      participants: [
        { userId: 'a', percent: 12.5 },
        { userId: 'b', percent: 87.5 },
      ],
    });

    expect(sumPaise(shares.map((entry) => entry.share))).toBe(99999);
    expect(shares[0].share).toBe(12499);
  });

  it('refuses percentages that do not add up to 100', () => {
    expect(() =>
      computeShares({
        method: 'percent',
        amount: 1000,
        participants: [
          { userId: 'a', percent: 50 },
          { userId: 'b', percent: 49.99 },
        ],
      }),
    ).toThrowError(expect.objectContaining({ code: 'SPLIT_MISMATCH' }));
  });

  it('never multiplies paise by a float', () => {
    // 1e11 paise at 33.33% would lose precision through a float multiply.
    const shares = computeShares({
      method: 'percent',
      amount: 100_000_000_000,
      participants: [
        { userId: 'a', percent: 33.33 },
        { userId: 'b', percent: 66.67 },
      ],
    });

    expect(shares[0].share).toBe(33_330_000_000);
    expect(sumPaise(shares.map((entry) => entry.share))).toBe(100_000_000_000);
  });
});

describe('recalculating after an amount change', () => {
  it('re-divides an equal split', () => {
    const shares = recalculateShares({
      method: 'equal',
      previousAmount: 50000,
      amount: 100,
      participants: [{ userId: 'a' }, { userId: 'b' }, { userId: 'c' }],
    });

    expect(shares.map((entry) => entry.share)).toEqual([34, 33, 33]);
  });

  it('scales other splits in proportion, last one taking the difference', () => {
    const shares = recalculateShares({
      method: 'amount',
      previousAmount: 50000,
      amount: 55000,
      participants: [
        { userId: 'a', share: 30000 },
        { userId: 'b', share: 20000 },
      ],
    });

    expect(shares.map((entry) => entry.share)).toEqual([33000, 22000]);
    expect(sumPaise(shares.map((entry) => entry.share))).toBe(55000);
  });

  it('stays exact at the top of the money range', () => {
    const shares = recalculateShares({
      method: 'percent',
      previousAmount: 99_999_999_999,
      amount: 100_000_000_000,
      participants: [
        { userId: 'a', share: 33_333_333_333 },
        { userId: 'b', share: 66_666_666_666 },
      ],
    });

    expect(sumPaise(shares.map((entry) => entry.share))).toBe(100_000_000_000);
  });
});

/** PLAN.md §6 invariant 1, over many random amounts and participant counts. */
describe('invariant: shares always add up to exactly the amount', () => {
  const pseudoRandom = (seed) => {
    let state = seed;
    return (max) => {
      state = (state * 1103515245 + 12345) % 2147483648;
      return state % max;
    };
  };

  it('holds for equal splits', () => {
    const next = pseudoRandom(7);

    for (let round = 0; round < 2000; round += 1) {
      const amount = next(5_000_000) + 1;
      const count = next(30) + 1;
      const shares = equalOf(amount, count).map((entry) => entry.share);

      expect(sumPaise(shares)).toBe(amount);
      expect(shares.every((share) => share >= 0)).toBe(true);
      // No two people differ by more than a paisa.
      expect(Math.max(...shares) - Math.min(...shares)).toBeLessThanOrEqual(1);
    }
  });

  it('holds for percent splits', () => {
    const next = pseudoRandom(11);

    for (let round = 0; round < 2000; round += 1) {
      const amount = next(5_000_000) + 1;
      const count = next(9) + 2;

      // Random basis points that still add up to exactly 100%.
      const points = [];
      let left = 10_000;
      for (let index = 0; index < count - 1; index += 1) {
        const take = next(Math.max(Math.floor(left / (count - index)) * 2, 1));
        points.push(take);
        left -= take;
      }
      points.push(left);

      const participants = points.map((bp, index) => ({
        userId: `user-${index}`,
        percent: bp / 100,
      }));

      const shares = computeShares({ method: 'percent', amount, participants }).map(
        (entry) => entry.share,
      );

      expect(sumPaise(shares)).toBe(amount);
    }
  });

  it('holds when an amount change rescales a split', () => {
    const next = pseudoRandom(13);

    for (let round = 0; round < 2000; round += 1) {
      const previousAmount = next(5_000_000) + 1;
      const amount = next(5_000_000) + 1;
      const count = next(9) + 2;

      const participants = equalOf(previousAmount, count);
      const shares = recalculateShares({
        method: 'amount',
        participants,
        previousAmount,
        amount,
      }).map((entry) => entry.share);

      expect(sumPaise(shares)).toBe(amount);
    }
  });
});
