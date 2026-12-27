import { env } from '../../config/env.js';
import { localStorage } from './local.js';

/**
 * The one place that knows which storage backs photos. Adding S3 means adding
 * `s3.js` with the same three methods and one more entry here; nothing in the
 * attachments module changes.
 */
const DRIVERS = { local: localStorage };

export const storage = DRIVERS[env.STORAGE_DRIVER];
