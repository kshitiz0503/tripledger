import { z } from 'zod';
import { LIMITS } from '../../config/constants.js';
import { objectId, trimmedText } from '../../shared/schemas.js';

const expenseIdParams = z.object({ expenseId: objectId }).strict();

export const listHistorySchema = { params: expenseIdParams };

export const addCommentSchema = {
  params: expenseIdParams,
  body: z.object({ text: trimmedText(LIMITS.REASON_MAX_LENGTH) }).strict(),
};
