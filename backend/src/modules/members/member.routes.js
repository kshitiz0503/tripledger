import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './member.controller.js';
import {
  addMemberSchema,
  changeRoleSchema,
  listMembersSchema,
  muteTripSchema,
  removeMemberSchema,
} from './member.validation.js';

export const memberRoutes = Router();

// Endpoint 17
memberRoutes.get(
  '/trips/:tripId/members',
  authenticate,
  validate(listMembersSchema),
  tripAccess(),
  controller.list,
);

// Endpoint 18
memberRoutes.post(
  '/trips/:tripId/members',
  authenticate,
  validate(addMemberSchema),
  tripAccess({ role: 'admin' }),
  controller.add,
);

// Endpoint 19
memberRoutes.patch(
  '/trips/:tripId/members/:userId',
  authenticate,
  validate(changeRoleSchema),
  tripAccess({ role: 'admin' }),
  controller.changeRole,
);

// Endpoint 57 — each member mutes the trip for themselves, so any member may
// call it and no role check applies.
memberRoutes.patch(
  '/trips/:tripId/notifications',
  authenticate,
  validate(muteTripSchema),
  tripAccess(),
  controller.setMuted,
);

// Endpoint 20 — members may remove themselves, so the role check is in the service.
memberRoutes.delete(
  '/trips/:tripId/members/:userId',
  authenticate,
  validate(removeMemberSchema),
  tripAccess(),
  controller.remove,
);
