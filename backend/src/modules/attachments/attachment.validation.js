import { z } from 'zod';
import { ATTACHMENT_SOURCES } from '../../config/constants.js';
import { isoDateTime, objectId, tripIdParams } from '../../shared/schemas.js';

const attachmentIdParams = z.object({ attachmentId: objectId }).strict();

/** Multipart text fields arrive as strings, so `source` is validated as one. */
export const uploadAttachmentSchema = {
  params: tripIdParams,
  body: z
    .object({
      source: z.enum(ATTACHMENT_SOURCES),
      capturedAt: isoDateTime.optional(),
    })
    .strict(),
};

export const attachmentIdSchema = { params: attachmentIdParams };

export const attachmentFileSchema = {
  params: attachmentIdParams,
  query: z
    .object({
      expires: z.string().regex(/^\d{1,15}$/, 'Invalid link.'),
      signature: z.string().min(1).max(200),
    })
    .strict(),
};
