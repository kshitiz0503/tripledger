import { z } from 'zod';
import {
  CATEGORIES,
  DISPUTE_REASONS,
  EXPENSE_STATUSES,
  LIMITS,
  PAYMENT_METHODS,
} from '../../config/constants.js';
import {
  currencyCode,
  isoDateTime,
  objectId,
  pageQueryShape,
  plainDate,
  tripIdParams,
  trimmedText,
  uuid,
} from '../../shared/schemas.js';
import { isValidTimeZone } from '../../shared/timezone.js';

const expenseIdParams = z.object({ expenseId: objectId }).strict();

const paise = z.number().int().min(0).max(LIMITS.MAX_AMOUNT_PAISE);
const amountPaise = z.number().int().min(1).max(LIMITS.MAX_AMOUNT_PAISE);

// Two decimal places, checked without trusting float equality.
const percent = z
  .number()
  .min(0)
  .max(100)
  .refine((value) => Math.abs(value * 100 - Math.round(value * 100)) < 1e-6, {
    message: 'Use at most 2 decimal places.',
  });

const participants = (shape) =>
  z
    .array(z.object(shape).strict())
    .min(1, 'Choose at least one person.')
    .max(LIMITS.MAX_SPLIT_PARTICIPANTS);

const splitSchema = z
  .discriminatedUnion('method', [
    z
      .object({ method: z.literal('equal'), participants: participants({ userId: objectId }) })
      .strict(),
    z
      .object({
        method: z.literal('amount'),
        participants: participants({ userId: objectId, amount: paise }),
      })
      .strict(),
    z
      .object({
        method: z.literal('percent'),
        participants: participants({ userId: objectId, percent }),
      })
      .strict(),
  ])
  .refine(
    (split) =>
      new Set(split.participants.map((entry) => entry.userId)).size === split.participants.length,
    { message: 'Each person can appear only once.', path: ['participants'] },
  );

const address = trimmedText(LIMITS.ADDRESS_MAX_LENGTH);

const locationSchema = z.discriminatedUnion('source', [
  z
    .object({
      source: z.literal('gps'),
      latitude: z.number().min(-90).max(90),
      longitude: z.number().min(-180).max(180),
      accuracyM: z.number().min(0).max(100_000).optional(),
      address: address.optional(),
    })
    .strict(),
  z.object({ source: z.literal('manual'), address }).strict(),
  z.object({ source: z.literal('none') }).strict(),
]);

const attachmentIds = z
  .array(objectId)
  .min(1, 'Attach at least one photo as proof.')
  .max(LIMITS.MAX_ATTACHMENTS_PER_EXPENSE);

const reason = trimmedText(LIMITS.REASON_MAX_LENGTH);

export const createExpenseSchema = {
  params: tripIdParams,
  body: z
    .object({
      clientId: uuid,
      description: trimmedText(LIMITS.DESCRIPTION_MAX_LENGTH),
      amount: amountPaise,
      currency: currencyCode.optional(),
      category: z.enum(CATEGORIES),
      paymentMethod: z.enum(PAYMENT_METHODS),
      paidBy: objectId,
      attachmentIds,
      recordedAt: isoDateTime.optional(),
      location: locationSchema,
      split: splitSchema,
    })
    .strict(),
};

export const listExpensesSchema = {
  params: tripIdParams,
  query: z
    .object({
      ...pageQueryShape,
      search: z.string().trim().max(LIMITS.SEARCH_MAX_LENGTH).optional(),
      paidBy: objectId.optional(),
      addedBy: objectId.optional(),
      category: z.enum(CATEGORIES).optional(),
      paymentMethod: z.enum(PAYMENT_METHODS).optional(),
      status: z.enum(EXPENSE_STATUSES).optional(),
      edited: z
        .enum(['true', 'false'])
        .transform((value) => value === 'true')
        .optional(),
      deleted: z.enum(['include', 'only']).optional(),
      from: plainDate.optional(),
      to: plainDate.optional(),
      // Which zone's calendar day `from` and `to` mean. Without it they are UTC
      // days, so a late-evening expense in India falls under the day before.
      tz: z
        .string()
        .trim()
        .max(64)
        .refine(isValidTimeZone, { message: 'Not a known time zone.' })
        .optional(),
    })
    .strict(),
};

export const expenseIdSchema = { params: expenseIdParams };

/** `addedBy`, `clientId` and `serverCreatedAt` are absent, so `.strict()` refuses them. */
export const updateExpenseSchema = {
  params: expenseIdParams,
  body: z
    .object({
      version: z.number().int().min(1),
      description: trimmedText(LIMITS.DESCRIPTION_MAX_LENGTH).optional(),
      amount: amountPaise.optional(),
      category: z.enum(CATEGORIES).optional(),
      paymentMethod: z.enum(PAYMENT_METHODS).optional(),
      paidBy: objectId.optional(),
      attachmentIds: attachmentIds.optional(),
      recordedAt: isoDateTime.optional(),
      location: locationSchema.optional(),
      split: splitSchema.optional(),
      reason: reason.optional(),
    })
    .strict(),
};

export const deleteExpenseSchema = {
  params: expenseIdParams,
  body: z.object({ reason }).strict(),
};

export const activitySchema = { query: z.object({ ...pageQueryShape }).strict() };

const comment = trimmedText(LIMITS.REASON_MAX_LENGTH);

/** Endpoint 36. The body is optional, so `prefault` supplies an empty one. */
export const confirmExpenseSchema = {
  params: expenseIdParams,
  body: z.object({ comment: comment.optional() }).strict().prefault({}),
};

/** Endpoint 37. API.md §3.5: a comment is required when the reason is `other`. */
export const disputeExpenseSchema = {
  params: expenseIdParams,
  body: z
    .object({ reason: z.enum(DISPUTE_REASONS), comment: comment.optional() })
    .strict()
    .refine((value) => value.reason !== 'other' || Boolean(value.comment), {
      message: 'Say what is wrong.',
      path: ['comment'],
    }),
};
