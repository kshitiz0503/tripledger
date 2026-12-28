import { respond, respondNoContent } from '../../shared/respond.js';
import * as attachmentService from '../attachments/attachment.service.js';
import * as expenseService from '../expenses/expense.service.js';
import * as dashboard from './trip.dashboard.js';
import { presentTripDetail, presentTripSummary } from './trip.presenter.js';
import * as tripService from './trip.service.js';

export const create = async (req, res) => {
  const { trip, membership } = await tripService.createTrip({
    ownerId: req.user.id,
    input: req.valid.body,
  });
  respond(res, 201, presentTripDetail(await dashboard.buildDetail({ trip, membership })));
};

export const list = async (req, res) => {
  const rows = await dashboard.listSummaries({
    userId: req.user.id,
    status: req.valid.query.status,
  });
  respond(res, 200, rows.map(presentTripSummary));
};

export const get = async (req, res) => {
  const detail = await dashboard.buildDetail({ trip: req.trip, membership: req.membership });
  respond(res, 200, presentTripDetail(detail));
};

export const update = async (req, res) => {
  // The cover is applied first: if the photo is not usable this answers 400
  // before anything about the trip has changed.
  if (req.valid.body.coverAttachmentId !== undefined) {
    await attachmentService.applyTripCover({
      trip: req.trip,
      userId: req.user.id,
      attachmentId: req.valid.body.coverAttachmentId,
    });
  }

  const trip = await tripService.update({
    trip: req.trip,
    input: req.valid.body,
    expenseCount: await expenseService.countForTrip(req.trip._id),
  });
  const detail = await dashboard.buildDetail({ trip, membership: req.membership });
  respond(res, 200, presentTripDetail(detail));
};

export const archive = async (req, res) => {
  await tripService.archive({ trip: req.trip, actorId: req.user.id });
  respondNoContent(res);
};
