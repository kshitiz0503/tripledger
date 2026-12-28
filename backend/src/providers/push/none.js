import { logger } from '../../shared/logger.js';

/**
 * Phase 1 delivery: the notification is already saved, and the app reads it from
 * endpoint 48, so there is nothing more to do. Adding Firebase later means
 * adding a sibling driver with this same `deliver`, and changing one setting.
 */
export const nonePush = {
  driver: 'none',

  async deliver(notifications, { unreadCounts } = {}) {
    if (notifications.length === 0) return { delivered: 0 };

    // `unreadCounts` is each recipient's new total. A real driver sends it as
    // the app icon badge; there is nothing to set without one.
    logger.debug(
      {
        driver: 'none',
        count: notifications.length,
        badges: Object.keys(unreadCounts ?? {}).length,
      },
      'notifications saved; no push driver configured',
    );
    return { delivered: 0 };
  },
};
