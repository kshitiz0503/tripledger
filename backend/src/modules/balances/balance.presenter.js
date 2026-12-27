export const presentBalances = ({ trip, members, balances, totalSpent, disputedCount }) => {
  const nameOf = new Map(
    members.map(({ member, user }) => [String(member.userId), user?.name ?? null]),
  );

  return {
    currency: trip.currency,
    totalSpent,
    disputedCount,
    members: balances.map((row) => ({
      userId: row.userId,
      name: nameOf.get(row.userId) ?? null,
      paid: row.paid,
      share: row.share,
      net: row.net,
    })),
  };
};
