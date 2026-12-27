import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { expenseAccess } from '../../middleware/expenseAccess.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './history.controller.js';
import { addCommentSchema, listHistorySchema } from './history.validation.js';

export const historyRoutes = Router();

// Endpoint 39
historyRoutes.get(
  '/expenses/:expenseId/history',
  authenticate,
  validate(listHistorySchema),
  expenseAccess,
  controller.list,
);

// Endpoint 38 — any active member may comment, which `expenseAccess` already
// establishes.
historyRoutes.post(
  '/expenses/:expenseId/comments',
  authenticate,
  validate(addCommentSchema),
  expenseAccess,
  controller.addComment,
);
