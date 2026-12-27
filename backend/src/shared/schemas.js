import { z } from 'zod';
import { CURRENCY_PATTERN, LIMITS, OBJECT_ID_PATTERN } from '../config/constants.js';

export const objectId = z.string().regex(OBJECT_ID_PATTERN, 'Must be a valid id.');

export const currencyCode = z.string().regex(CURRENCY_PATTERN, 'Must be a 3-letter code.');

/** Every `/trips/:tripId/...` route validates its id with this before `tripAccess`. */
export const tripIdParams = z.object({ tripId: objectId }).strict();

/** Trip start and end are plain dates, not instants. */
export const plainDate = z.iso.date();

export const isoDateTime = z.iso.datetime();

export const uuid = z.uuid();

export const pageQueryShape = {
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce
    .number()
    .int()
    .min(1)
    .max(LIMITS.PAGE_LIMIT_MAX)
    .default(LIMITS.PAGE_LIMIT_DEFAULT),
};

export const trimmedText = (max) => z.string().trim().min(1).max(max);

/** E.164, so the uniqueness index compares one canonical form. */
export const phoneNumber = z
  .string()
  .trim()
  .regex(/^\+[1-9]\d{7,14}$/, 'Use the international format, such as +919000000000.');

export const password = z
  .string()
  .min(LIMITS.PASSWORD_MIN_LENGTH, `Use at least ${LIMITS.PASSWORD_MIN_LENGTH} characters.`)
  .max(LIMITS.PASSWORD_MAX_LENGTH);
