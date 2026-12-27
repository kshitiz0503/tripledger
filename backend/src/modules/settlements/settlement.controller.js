import { respond, respondNoContent } from '../../shared/respond.js';
import * as balanceService from '../balances/balance.service.js';
import * as memberService from '../members/member.service.js';
import { planSettlements } from './plan.js';
import { presentPlan, presentSettlement } from './settlement.presenter.js';
import * as settlementService from './settlement.service.js';

const namesFor = async (tripId) => {
  const members = await memberService.listMembersWithUsers({ tripId });
  return new Map(members.map(({ member, user }) => [String(member.userId), user?.name ?? null]));
};

export const plan = async (req, res) => {
  const { balances, members } = await balanceService.forTrip({ trip: req.trip });
  const nameOf = new Map(
    members.map(({ member, user }) => [String(member.userId), user?.name ?? null]),
  );
  respond(res, 200, presentPlan(planSettlements(balances), nameOf));
};

export const record = async (req, res) => {
  const { settlement, isNew } = await settlementService.record({
    trip: req.trip,
    membership: req.membership,
    userId: req.user.id,
    input: req.valid.body,
  });
  respond(res, isNew ? 201 : 200, presentSettlement(settlement, await namesFor(req.trip._id)));
};

export const list = async (req, res) => {
  const settlements = await settlementService.listForTrip({ tripId: req.trip._id });
  const nameOf = await namesFor(req.trip._id);
  respond(
    res,
    200,
    settlements.map((settlement) => presentSettlement(settlement, nameOf)),
  );
};

export const cancel = async (req, res) => {
  await settlementService.cancel({
    settlementId: req.valid.params.settlementId,
    userId: req.user.id,
    reason: req.valid.body.reason,
  });
  respondNoContent(res);
};
