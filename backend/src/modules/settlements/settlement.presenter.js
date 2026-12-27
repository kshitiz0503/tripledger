export const presentSettlement = (settlement, nameOf) => ({
  id: settlement._id.toString(),
  from: { id: settlement.from.toString(), name: nameOf.get(String(settlement.from)) ?? null },
  to: { id: settlement.to.toString(), name: nameOf.get(String(settlement.to)) ?? null },
  amount: settlement.amount,
  paymentMethod: settlement.paymentMethod,
  reference: settlement.reference ?? null,
  recordedBy: {
    id: settlement.recordedBy.toString(),
    name: nameOf.get(String(settlement.recordedBy)) ?? null,
  },
  status: settlement.status,
  recordedAt: settlement.createdAt.toISOString(),
});

export const presentPlan = (transfers, nameOf) =>
  transfers.map((transfer) => ({
    from: { id: transfer.from, name: nameOf.get(transfer.from) ?? null },
    to: { id: transfer.to, name: nameOf.get(transfer.to) ?? null },
    amount: transfer.amount,
  }));
