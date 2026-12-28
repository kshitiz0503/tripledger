import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './notification.controller.js';
import { listNotificationsSchema, notificationIdSchema } from './notification.validation.js';

export const notificationRoutes = Router();

// Endpoint 48
notificationRoutes.get(
  '/notifications',
  authenticate,
  validate(listNotificationsSchema),
  controller.list,
);

// Endpoint 58 — just the number, so the badge costs one small query.
notificationRoutes.get('/notifications/unread-count', authenticate, controller.unreadCount);

// Endpoint 50 — declared before 49 for readability; the paths cannot collide,
// since this one has no id segment.
notificationRoutes.patch('/notifications/read-all', authenticate, controller.markAllRead);

// Endpoint 49
notificationRoutes.patch(
  '/notifications/:notificationId/read',
  authenticate,
  validate(notificationIdSchema),
  controller.markRead,
);
