import { CATEGORIES } from '../../config/constants.js';

/**
 * Endpoint 45's `byCategory`, as a plain function over the live expenses the
 * balance service already loaded. Categories are emitted in the fixed order
 * from `constants.js`, and a category nobody spent on is left out.
 */
export const totalsByCategory = (expenses) => {
  const totals = new Map(CATEGORIES.map((category) => [category, { amount: 0, count: 0 }]));

  for (const expense of expenses) {
    const row = totals.get(expense.category);
    if (!row) continue;
    row.amount += expense.amount;
    row.count += 1;
  }

  return CATEGORIES.filter((category) => totals.get(category).count > 0).map((category) => ({
    category,
    amount: totals.get(category).amount,
    count: totals.get(category).count,
  }));
};
