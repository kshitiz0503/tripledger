import { respond } from '../../shared/respond.js';
import * as balanceService from '../balances/balance.service.js';
import { presentSummary } from './report.presenter.js';
import { totalsByCategory } from './summary.js';

export const summary = async (req, res) => {
  const { members, balances, expenses, totalSpent } = await balanceService.forTrip({
    trip: req.trip,
  });

  respond(
    res,
    200,
    presentSummary({ members, balances, totalSpent, byCategory: totalsByCategory(expenses) }),
  );
};
