import { z } from 'zod';
import { LIMITS, TRIP_STATUSES } from '../../config/constants.js';
import {
  currencyCode,
  objectId,
  plainDate,
  tripIdParams,
  trimmedText,
} from '../../shared/schemas.js';

const name = trimmedText(LIMITS.NAME_MAX_LENGTH);
const destination = trimmedText(LIMITS.ADDRESS_MAX_LENGTH);

export const createTripSchema = {
  body: z
    .object({
      name,
      destination,
      startDate: plainDate,
      endDate: plainDate,
      currency: currencyCode.default('INR'),
      requirePayerConfirmation: z.boolean().default(false),
    })
    .strict()
    .refine((value) => value.endDate >= value.startDate, {
      message: 'The end date must be on or after the start date.',
      path: ['endDate'],
    }),
};

export const listTripsSchema = {
  query: z.object({ status: z.enum(TRIP_STATUSES).optional() }).strict(),
};

export const tripIdSchema = { params: tripIdParams };

export const updateTripSchema = {
  params: tripIdParams,
  body: z
    .object({
      name: name.optional(),
      destination: destination.optional(),
      startDate: plainDate.optional(),
      endDate: plainDate.optional(),
      currency: currencyCode.optional(),
      requirePayerConfirmation: z.boolean().optional(),
      // Absent leaves the cover alone; `null` removes it. Admin-only, which the
      // route's `tripAccess({ role: 'admin' })` already enforces.
      coverAttachmentId: objectId.nullable().optional(),
    })
    .strict(),
};
