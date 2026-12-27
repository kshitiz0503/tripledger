import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { validate } from '../../middleware/validate.js';
import { tripIdSchema } from '../trips/trip.validation.js';
import * as controller from './report.controller.js';

export const reportRoutes = Router();

// Endpoint 45
reportRoutes.get(
  '/trips/:tripId/reports/summary',
  authenticate,
  validate(tripIdSchema),
  tripAccess(),
  controller.summary,
);
