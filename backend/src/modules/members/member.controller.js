import { respond, respondNoContent } from '../../shared/respond.js';
import { presentMember } from './member.presenter.js';
import * as memberService from './member.service.js';

export const list = async (req, res) => {
  const members = await memberService.listMembersWithUsers({ tripId: req.trip._id });
  respond(res, 200, members.map(presentMember));
};

export const add = async (req, res) => {
  const { member, user } = await memberService.addFromContacts({
    tripId: req.trip._id,
    actorId: req.user.id,
    userId: req.valid.body.userId,
  });
  respond(res, 201, presentMember({ member, user }));
};

export const changeRole = async (req, res) => {
  const updated = await memberService.changeRole({
    tripId: req.trip._id,
    userId: req.valid.params.userId,
    role: req.valid.body.role,
    actorId: req.user.id,
  });
  respond(res, 200, presentMember(updated));
};

export const remove = async (req, res) => {
  await memberService.removeMember({
    tripId: req.trip._id,
    userId: req.valid.params.userId,
    actorId: req.user.id,
    actorRole: req.membership.role,
  });
  respondNoContent(res);
};
