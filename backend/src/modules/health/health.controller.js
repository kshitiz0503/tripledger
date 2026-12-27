import { respond } from '../../shared/respond.js';
import { checkHealth } from './health.service.js';

export const get = async (_req, res) => {
  respond(res, 200, checkHealth());
};
