import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { geocodeLimiter } from '../../middleware/rateLimit.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './geocode.controller.js';
import { reverseGeocodeSchema } from './geocode.validation.js';

export const geocodeRoutes = Router();

// Endpoint 54
geocodeRoutes.get(
  '/geocode/reverse',
  authenticate,
  geocodeLimiter,
  validate(reverseGeocodeSchema),
  controller.reverse,
);
