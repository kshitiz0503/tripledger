import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { validate } from '../../middleware/validate.js';
import { tripIdSchema } from '../trips/trip.validation.js';
import * as controller from './balance.controller.js';

export const balanceRoutes = Router();

// Endpoint 40
balanceRoutes.get(
  '/trips/:tripId/balances',
  authenticate,
  validate(tripIdSchema),
  tripAccess(),
  controller.get,
);
