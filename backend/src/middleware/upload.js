import multer from 'multer';
import { LIMITS } from '../config/constants.js';

/**
 * Memory storage, so nothing untrusted ever reaches the disk: the bytes are
 * validated and re-encoded by sharp first, and only the result is stored.
 * There is deliberately no `fileFilter` on the declared MIME type — the real
 * file contents decide, in `image.js`.
 */
export const uploadOneImage = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: LIMITS.UPLOAD_BYTES, files: 1, fields: 8, parts: 10 },
}).single('file');
