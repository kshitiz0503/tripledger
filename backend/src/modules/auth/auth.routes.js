import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import {
  loginCodeRequestLimiter,
  loginCodeVerifyLimiter,
  loginLimiter,
  registerLimiter,
} from '../../middleware/rateLimit.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './auth.controller.js';
import {
  loginSchema,
  loginWithCodeSchema,
  refreshTokenSchema,
  registerSchema,
  requestLoginCodeSchema,
} from './auth.validation.js';

export const authRoutes = Router();

// Endpoint 1 (Public)
authRoutes.post('/auth/register', registerLimiter, validate(registerSchema), controller.register);

// Endpoint 2 (Public)
authRoutes.post('/auth/login', loginLimiter, validate(loginSchema), controller.login);

// Endpoint 55 (Public) — ask for a sign-in code by email
authRoutes.post(
  '/auth/otp/request',
  loginCodeRequestLimiter,
  validate(requestLoginCodeSchema),
  controller.requestLoginCode,
);

// Endpoint 56 (Public) — sign in with that code
authRoutes.post(
  '/auth/otp/verify',
  loginCodeVerifyLimiter,
  validate(loginWithCodeSchema),
  controller.loginWithCode,
);

// Endpoint 3 (Public, needs a refresh token)
authRoutes.post('/auth/refresh', validate(refreshTokenSchema), controller.refresh);

// Endpoint 4
authRoutes.post('/auth/logout', authenticate, validate(refreshTokenSchema), controller.logout);
