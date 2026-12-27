import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { expenseAccess } from '../../middleware/expenseAccess.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './expense.controller.js';
import {
  activitySchema,
  confirmExpenseSchema,
  createExpenseSchema,
  deleteExpenseSchema,
  disputeExpenseSchema,
  expenseIdSchema,
  listExpensesSchema,
  updateExpenseSchema,
} from './expense.validation.js';

export const expenseRoutes = Router();

// Endpoint 11
expenseRoutes.get(
  '/users/me/activity',
  authenticate,
  validate(activitySchema),
  controller.activity,
);

// Endpoint 30
expenseRoutes.post(
  '/trips/:tripId/expenses',
  authenticate,
  validate(createExpenseSchema),
  tripAccess(),
  controller.create,
);

// Endpoint 31
expenseRoutes.get(
  '/trips/:tripId/expenses',
  authenticate,
  validate(listExpensesSchema),
  tripAccess(),
  controller.list,
);

// Endpoint 32
expenseRoutes.get(
  '/expenses/:expenseId',
  authenticate,
  validate(expenseIdSchema),
  expenseAccess,
  controller.get,
);

// Endpoint 33
expenseRoutes.patch(
  '/expenses/:expenseId',
  authenticate,
  validate(updateExpenseSchema),
  expenseAccess,
  controller.update,
);

// Endpoint 36
expenseRoutes.post(
  '/expenses/:expenseId/confirm',
  authenticate,
  validate(confirmExpenseSchema),
  expenseAccess,
  controller.confirm,
);

// Endpoint 37
expenseRoutes.post(
  '/expenses/:expenseId/dispute',
  authenticate,
  validate(disputeExpenseSchema),
  expenseAccess,
  controller.dispute,
);

// Endpoint 34
expenseRoutes.delete(
  '/expenses/:expenseId',
  authenticate,
  validate(deleteExpenseSchema),
  expenseAccess,
  controller.remove,
);
