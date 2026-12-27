export const presentSummary = ({ members, balances, totalSpent, byCategory }) => {
  const nameOf = new Map(
    members.map(({ member, user }) => [String(member.userId), user?.name ?? null]),
  );

  return {
    totalSpent,
    byCategory,
    byPerson: balances.map((row) => ({
      userId: row.userId,
      name: nameOf.get(row.userId) ?? null,
      paid: row.paid,
      share: row.share,
    })),
  };
};
