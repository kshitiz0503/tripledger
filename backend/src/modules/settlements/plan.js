/**
 * Endpoint 41. A sort-once two-pointer sweep: the lists are ordered once and
 * never again, which is what makes the output reproducible. Re-sorting after
 * each transfer (a max-heap) yields a different, also-valid plan and would not
 * match the documented example in API.md §3.6.
 *
 * Largest debt meets largest credit until everyone reaches zero, so the plan
 * needs at most (members − 1) repayments.
 */
const byRemainingThenUserId = (left, right) =>
  right.remaining - left.remaining ||
  (left.userId < right.userId ? -1 : left.userId > right.userId ? 1 : 0);

export const planSettlements = (balances) => {
  const creditors = balances
    .filter((balance) => balance.net > 0)
    .map((balance) => ({ userId: String(balance.userId), remaining: balance.net }))
    .sort(byRemainingThenUserId);

  const debtors = balances
    .filter((balance) => balance.net < 0)
    .map((balance) => ({ userId: String(balance.userId), remaining: -balance.net }))
    .sort(byRemainingThenUserId);

  const transfers = [];
  let debtor = 0;
  let creditor = 0;

  while (debtor < debtors.length && creditor < creditors.length) {
    const amount = Math.min(debtors[debtor].remaining, creditors[creditor].remaining);

    transfers.push({ from: debtors[debtor].userId, to: creditors[creditor].userId, amount });

    debtors[debtor].remaining -= amount;
    creditors[creditor].remaining -= amount;

    if (debtors[debtor].remaining === 0) debtor += 1;
    if (creditors[creditor].remaining === 0) creditor += 1;
  }

  return transfers;
};
