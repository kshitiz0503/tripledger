import { z } from 'zod';
import { objectId, pageQueryShape } from '../../shared/schemas.js';

export const listNotificationsSchema = {
  query: z
    .object({
      ...pageQueryShape,
      unread: z
        .enum(['true', 'false'])
        .transform((value) => value === 'true')
        .optional(),
    })
    .strict(),
};

export const notificationIdSchema = {
  params: z.object({ notificationId: objectId }).strict(),
};
