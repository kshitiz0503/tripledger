/**
 * API.md §3.6, as a plain function over integer paise:
 *
 *   net = paid − share + repaymentsSent − repaymentsReceived
 *
 * A positive net means the person is owed money. Soft-deleted expenses and
 * cancelled settlements are left out by the caller, which is what keeps every
 * trip's nets adding up to exactly 0. Members who left still appear, with their
 * historical figures intact.
 */
export const computeBalances = ({ memberIds, expenses, settlements }) => {
  const totals = new Map(
    memberIds.map((id) => [
      String(id),
      { userId: String(id), paid: 0, share: 0, sent: 0, received: 0 },
    ]),
  );

  for (const expense of expenses) {
    const payer = totals.get(String(expense.paidBy));
    if (payer) payer.paid += expense.amount;

    for (const participant of expense.participants) {
      const row = totals.get(String(participant.userId));
      if (row) row.share += participant.share;
    }
  }

  for (const settlement of settlements) {
    const from = totals.get(String(settlement.from));
    const to = totals.get(String(settlement.to));
    if (from) from.sent += settlement.amount;
    if (to) to.received += settlement.amount;
  }

  return memberIds.map((id) => {
    const { userId, paid, share, sent, received } = totals.get(String(id));
    return { userId, paid, share, net: paid - share + sent - received };
  });
};

export const totalSpent = (expenses) =>
  expenses.reduce((total, expense) => total + expense.amount, 0);
