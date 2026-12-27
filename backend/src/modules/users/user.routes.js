import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './user.controller.js';
import { changePasswordSchema, contactsSchema, updateProfileSchema } from './user.validation.js';

export const userRoutes = Router();

// Endpoint 7
userRoutes.get('/users/me', authenticate, controller.getMe);

// Endpoint 8
userRoutes.patch('/users/me', authenticate, validate(updateProfileSchema), controller.updateMe);

// Endpoint 10
userRoutes.get('/users/me/contacts', authenticate, validate(contactsSchema), controller.contacts);

// Endpoint 9
userRoutes.patch(
  '/users/me/password',
  authenticate,
  validate(changePasswordSchema),
  controller.changePassword,
);
