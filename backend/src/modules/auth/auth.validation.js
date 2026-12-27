import { z } from 'zod';
import { LIMITS } from '../../config/constants.js';
import { password, phoneNumber, trimmedText } from '../../shared/schemas.js';

export const registerSchema = {
  body: z
    .object({
      name: trimmedText(LIMITS.NAME_MAX_LENGTH),
      email: z.email().max(254).optional(),
      phone: phoneNumber.optional(),
      password,
    })
    .strict()
    .refine((value) => Boolean(value.email || value.phone), {
      message: 'Give an email address or a phone number.',
      path: ['email'],
    }),
};

export const loginSchema = {
  body: z
    .object({
      identifier: trimmedText(254),
      password: z.string().min(1).max(LIMITS.PASSWORD_MAX_LENGTH),
    })
    .strict(),
};

export const refreshTokenSchema = {
  body: z.object({ refreshToken: z.string().min(1).max(500) }).strict(),
};

export const requestLoginCodeSchema = {
  body: z.object({ identifier: trimmedText(254) }).strict(),
};

// Digits only and exactly the expected length, so nothing else reaches argon2.
export const loginWithCodeSchema = {
  body: z
    .object({
      identifier: trimmedText(254),
      code: z
        .string()
        .trim()
        .regex(new RegExp(`^\\d{${LIMITS.LOGIN_CODE_DIGITS}}$`), 'Enter the 6-digit code.'),
    })
    .strict(),
};
