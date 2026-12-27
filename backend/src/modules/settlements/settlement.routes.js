import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { validate } from '../../middleware/validate.js';
import { tripIdSchema } from '../trips/trip.validation.js';
import * as controller from './settlement.controller.js';
import {
  cancelSettlementSchema,
  listSettlementsSchema,
  recordSettlementSchema,
} from './settlement.validation.js';

export const settlementRoutes = Router();

// Endpoint 41
settlementRoutes.get(
  '/trips/:tripId/settlements/plan',
  authenticate,
  validate(tripIdSchema),
  tripAccess(),
  controller.plan,
);

// Endpoint 42
settlementRoutes.post(
  '/trips/:tripId/settlements',
  authenticate,
  validate(recordSettlementSchema),
  tripAccess(),
  controller.record,
);

// Endpoint 43
settlementRoutes.get(
  '/trips/:tripId/settlements',
  authenticate,
  validate(listSettlementsSchema),
  tripAccess(),
  controller.list,
);

// Endpoint 44 — the document names its trip, so membership is checked in the
// service rather than by `tripAccess`.
settlementRoutes.delete(
  '/settlements/:settlementId',
  authenticate,
  validate(cancelSettlementSchema),
  controller.cancel,
);
