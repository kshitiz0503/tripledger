import { respond } from '../../shared/respond.js';
import { presentBalances } from './balance.presenter.js';
import * as balanceService from './balance.service.js';

export const get = async (req, res) => {
  const result = await balanceService.forTrip({ trip: req.trip });
  respond(res, 200, presentBalances(result));
};
