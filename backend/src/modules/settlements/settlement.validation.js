import { z } from 'zod';
import { LIMITS, PAYMENT_METHODS } from '../../config/constants.js';
import { objectId, tripIdParams, trimmedText, uuid } from '../../shared/schemas.js';

export const recordSettlementSchema = {
  params: tripIdParams,
  body: z
    .object({
      clientId: uuid,
      from: objectId,
      to: objectId,
      amount: z.number().int().min(1).max(LIMITS.MAX_AMOUNT_PAISE),
      paymentMethod: z.enum(PAYMENT_METHODS),
      reference: trimmedText(LIMITS.REASON_MAX_LENGTH).optional(),
    })
    .strict(),
};

export const listSettlementsSchema = { params: tripIdParams };

export const cancelSettlementSchema = {
  params: z.object({ settlementId: objectId }).strict(),
  body: z.object({ reason: trimmedText(LIMITS.REASON_MAX_LENGTH) }).strict(),
};
