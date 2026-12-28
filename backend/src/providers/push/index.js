import { env } from '../../config/env.js';
import { nonePush } from './none.js';

/**
 * The one place that knows how a notification reaches a phone. In-app
 * notifications never depend on it: they are rows the app reads.
 */
const DRIVERS = { none: nonePush };

export const push = DRIVERS[env.PUSH_DRIVER];
