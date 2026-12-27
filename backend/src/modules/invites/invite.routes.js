import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { invitePreviewLimiter } from '../../middleware/rateLimit.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './invite.controller.js';
import {
  createInviteSchema,
  inviteCodeSchema,
  listInvitesSchema,
  revokeInviteSchema,
} from './invite.validation.js';

export const inviteRoutes = Router();

// Endpoint 21
inviteRoutes.post(
  '/trips/:tripId/invites',
  authenticate,
  validate(createInviteSchema),
  tripAccess({ role: 'admin' }),
  controller.create,
);

// Endpoint 22
inviteRoutes.get(
  '/trips/:tripId/invites',
  authenticate,
  validate(listInvitesSchema),
  tripAccess({ role: 'admin' }),
  controller.list,
);

// Endpoint 23
inviteRoutes.delete(
  '/trips/:tripId/invites/:inviteId',
  authenticate,
  validate(revokeInviteSchema),
  tripAccess({ role: 'admin' }),
  controller.revoke,
);

// Endpoint 24 (Public)
inviteRoutes.get(
  '/invites/:code',
  invitePreviewLimiter,
  validate(inviteCodeSchema),
  controller.preview,
);

// Endpoint 25
inviteRoutes.post(
  '/invites/:code/accept',
  authenticate,
  validate(inviteCodeSchema),
  controller.accept,
);
