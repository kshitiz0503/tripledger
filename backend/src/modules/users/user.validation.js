import { z } from 'zod';
import { LIMITS } from '../../config/constants.js';
import { currencyCode, objectId, password, trimmedText } from '../../shared/schemas.js';

export const updateProfileSchema = {
  body: z
    .object({
      name: trimmedText(LIMITS.NAME_MAX_LENGTH).optional(),
      preferences: z
        .object({
          pushEnabled: z.boolean().optional(),
          askLocation: z.boolean().optional(),
          currency: currencyCode.optional(),
        })
        .strict()
        .optional(),
    })
    .strict(),
};

export const changePasswordSchema = {
  body: z
    .object({
      currentPassword: z.string().min(1).max(LIMITS.PASSWORD_MAX_LENGTH),
      newPassword: password,
    })
    .strict(),
};

export const contactsSchema = {
  query: z.object({ excludeTripId: objectId.optional() }).strict(),
};
