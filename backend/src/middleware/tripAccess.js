import { ApiError } from '../shared/ApiError.js';
import * as memberService from '../modules/members/member.service.js';
import * as tripService from '../modules/trips/trip.service.js';

/**
 * Guards every `/trips/:tripId/...` route. A non-member gets 404 and never 403,
 * because a 403 would confirm that the trip exists. Runs after `validate`, so
 * `tripId` has already been checked and can never reach a query as an operator.
 */
export const tripAccess =
  ({ role } = {}) =>
  async (req, _res, next) => {
    const tripId = req.valid?.params?.tripId;
    if (!tripId) throw ApiError.notFound('Trip');

    const trip = await tripService.findById(tripId);
    if (!trip) throw ApiError.notFound('Trip');

    const membership = await memberService.findActiveMembership({ tripId, userId: req.user.id });
    if (!membership) throw ApiError.notFound('Trip');

    if (role && membership.role !== role) throw ApiError.forbidden();
    if (!tripService.isReadRequest(req.method)) tripService.assertNotArchived(trip);

    req.trip = trip;
    req.membership = membership;
    next();
  };
