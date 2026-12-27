import { respond } from '../../shared/respond.js';
import * as geocodeService from './geocode.service.js';

export const reverse = async (req, res) => {
  const result = await geocodeService.reverse(req.valid.query);
  respond(res, 200, { address: result.address, attribution: result.attribution });
};
