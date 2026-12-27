import { setTimeout as wait } from 'node:timers/promises';
import { env } from '../../config/env.js';
import { logger } from '../../shared/logger.js';

const MIN_INTERVAL_MS = 1000;

/**
 * The one tolerated piece of module-level state in Phase 1 (PLAN.md §2 rule 5).
 * The public Nominatim service allows one request per second for the whole
 * application, so every lookup is chained through this promise. Running a second
 * copy of the API would need this moved to a shared store.
 */
let chain = Promise.resolve();
let lastSentAt = 0;

const schedule = (work) => {
  const result = chain.then(async () => {
    const waitMs = lastSentAt + MIN_INTERVAL_MS - Date.now();
    if (waitMs > 0) await wait(waitMs);
    lastSentAt = Date.now();
    return work();
  });

  // The queue must survive a failed lookup, so the chain swallows the rejection
  // while the caller still receives it.
  chain = result.then(
    () => undefined,
    () => undefined,
  );
  return result;
};

export const nominatimGeocoder = {
  provider: 'nominatim',
  attribution: '© OpenStreetMap contributors',

  reverse: ({ latitude, longitude }) =>
    schedule(async () => {
      const url = new URL('reverse', `${env.NOMINATIM_BASE_URL}/`);
      url.searchParams.set('format', 'jsonv2');
      url.searchParams.set('lat', String(latitude));
      url.searchParams.set('lon', String(longitude));

      try {
        const response = await fetch(url, {
          headers: {
            // The public service requires a User-Agent that identifies the app.
            'User-Agent': env.NOMINATIM_USER_AGENT,
            Accept: 'application/json',
          },
          signal: AbortSignal.timeout(env.GEOCODE_TIMEOUT_MS),
        });

        if (!response.ok) {
          logger.warn({ provider: 'nominatim', status: response.status }, 'address lookup refused');
          return null;
        }

        const body = await response.json();
        return typeof body?.display_name === 'string' ? body.display_name : null;
      } catch (error) {
        // Slow or down is not an error for the caller: the expense saves with
        // its coordinates and no address.
        logger.warn({ err: error, provider: 'nominatim' }, 'address lookup failed');
        return null;
      }
    }),
};
