import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './trip.controller.js';
import {
  createTripSchema,
  listTripsSchema,
  tripIdSchema,
  updateTripSchema,
} from './trip.validation.js';

export const tripRoutes = Router();

// Endpoint 12
tripRoutes.post('/trips', authenticate, validate(createTripSchema), controller.create);

// Endpoint 13
tripRoutes.get('/trips', authenticate, validate(listTripsSchema), controller.list);

// Endpoint 14
tripRoutes.get(
  '/trips/:tripId',
  authenticate,
  validate(tripIdSchema),
  tripAccess(),
  controller.get,
);

// Endpoint 15
tripRoutes.patch(
  '/trips/:tripId',
  authenticate,
  validate(updateTripSchema),
  tripAccess({ role: 'admin' }),
  controller.update,
);

// Endpoint 16
tripRoutes.delete(
  '/trips/:tripId',
  authenticate,
  validate(tripIdSchema),
  tripAccess({ role: 'admin' }),
  controller.archive,
);
