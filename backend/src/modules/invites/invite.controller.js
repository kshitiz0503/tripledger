import { respond, respondNoContent } from '../../shared/respond.js';
import * as dashboard from '../trips/trip.dashboard.js';
import { presentTripDetail } from '../trips/trip.presenter.js';
import { presentInvite, presentInvitePreview } from './invite.presenter.js';
import * as inviteService from './invite.service.js';

export const create = async (req, res) => {
  const invite = await inviteService.createInvite({
    tripId: req.trip._id,
    createdBy: req.user.id,
    expiresInDays: req.valid.body.expiresInDays,
    maxUses: req.valid.body.maxUses,
  });
  respond(res, 201, presentInvite(invite));
};

export const list = async (req, res) => {
  const invites = await inviteService.listUsable(req.trip._id);
  respond(res, 200, invites.map(presentInvite));
};

export const revoke = async (req, res) => {
  await inviteService.revoke({ tripId: req.trip._id, inviteId: req.valid.params.inviteId });
  respondNoContent(res);
};

export const preview = async (req, res) => {
  respond(res, 200, presentInvitePreview(await inviteService.preview(req.valid.params.code)));
};

export const accept = async (req, res) => {
  const { trip, membership } = await inviteService.accept({
    code: req.valid.params.code,
    userId: req.user.id,
  });
  respond(res, 200, presentTripDetail(await dashboard.buildDetail({ trip, membership })));
};
