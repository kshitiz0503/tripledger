import { ApiError } from '../shared/ApiError.js';
import * as expenseService from '../modules/expenses/expense.service.js';
import * as memberService from '../modules/members/member.service.js';
import * as tripService from '../modules/trips/trip.service.js';

/**
 * PLAN.md §4 for `/expenses/:expenseId`: load the document, resolve its trip,
 * then check membership. The id in the URL grants nothing on its own, and a
 * non-member gets 404 rather than a 403 that would confirm the expense exists.
 */
export const expenseAccess = async (req, _res, next) => {
  const expense = await expenseService.findById(req.valid.params.expenseId);
  if (!expense) throw ApiError.notFound('Expense');

  const membership = await memberService.assertActiveMembership({
    tripId: expense.tripId,
    userId: req.user.id,
    what: 'Expense',
  });

  const trip = await tripService.findById(expense.tripId);
  if (!trip) throw ApiError.notFound('Expense');

  if (!tripService.isReadRequest(req.method)) tripService.assertNotArchived(trip);

  req.expense = expense;
  req.trip = trip;
  req.membership = membership;
  next();
};
