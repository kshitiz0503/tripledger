import { z } from 'zod';
import { LIMITS } from '../../config/constants.js';
import { objectId, tripIdParams } from '../../shared/schemas.js';

// Only the alphabet `randomInviteCode` draws from, so a code can never carry a
// regular-expression or operator payload into a query.
const inviteCodeParams = z
  .object({
    code: z
      .string()
      .trim()
      .regex(/^[0-9A-Za-z]{6,32}$/, 'Not a valid invite code.'),
  })
  .strict();

export const createInviteSchema = {
  params: tripIdParams,
  body: z
    .object({
      expiresInDays: z.coerce
        .number()
        .int()
        .min(1)
        .max(LIMITS.INVITE_MAX_EXPIRY_DAYS)
        .default(LIMITS.INVITE_DEFAULT_EXPIRY_DAYS),
      maxUses: z.coerce
        .number()
        .int()
        .min(1)
        .max(LIMITS.INVITE_MAX_USES)
        .default(LIMITS.INVITE_DEFAULT_MAX_USES),
    })
    .strict()
    // `prefault` and not `default`: Express 5 leaves `req.body` undefined when a
    // request carries no body, and a plain `default({})` is returned verbatim,
    // skipping the field defaults above.
    .prefault({}),
};

export const listInvitesSchema = { params: tripIdParams };

export const revokeInviteSchema = {
  params: z.object({ tripId: objectId, inviteId: objectId }).strict(),
};

export const inviteCodeSchema = { params: inviteCodeParams };
