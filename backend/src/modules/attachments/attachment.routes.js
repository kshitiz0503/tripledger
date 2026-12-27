import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate.js';
import { uploadLimiter } from '../../middleware/rateLimit.js';
import { tripAccess } from '../../middleware/tripAccess.js';
import { uploadOneImage } from '../../middleware/upload.js';
import { validate } from '../../middleware/validate.js';
import * as controller from './attachment.controller.js';
import {
  attachmentFileSchema,
  attachmentIdSchema,
  uploadAttachmentSchema,
} from './attachment.validation.js';

export const attachmentRoutes = Router();

// Endpoint 26 — multer runs first, because it is what fills `req.body` from the
// multipart request that `validate` then checks.
attachmentRoutes.post(
  '/trips/:tripId/attachments',
  authenticate,
  uploadLimiter,
  uploadOneImage,
  validate(uploadAttachmentSchema),
  tripAccess(),
  controller.upload,
);

// Endpoint 27
attachmentRoutes.get(
  '/attachments/:attachmentId/url',
  authenticate,
  validate(attachmentIdSchema),
  controller.signedUrl,
);

// The target of endpoint 27's link. Public by design: the signature is the
// credential, so no bearer token is involved and no bucket is ever public.
attachmentRoutes.get(
  '/attachments/:attachmentId/file',
  validate(attachmentFileSchema),
  controller.file,
);

// Endpoint 28
attachmentRoutes.delete(
  '/attachments/:attachmentId',
  authenticate,
  validate(attachmentIdSchema),
  controller.remove,
);
