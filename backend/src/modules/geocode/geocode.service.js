import { LIMITS } from '../../config/constants.js';
import { geocoder } from '../../providers/geocoder/index.js';
import { GeocodeCache } from './geocodeCache.model.js';

const cacheKey = ({ latitude, longitude }) =>
  `${latitude.toFixed(LIMITS.GEOCODE_CACHE_PRECISION)},${longitude.toFixed(LIMITS.GEOCODE_CACHE_PRECISION)}`;

export const reverse = async ({ latitude, longitude }) => {
  const key = cacheKey({ latitude, longitude });

  const cached = await GeocodeCache.findOne({ key });
  if (cached) return { address: cached.address, attribution: geocoder.attribution };

  const address = await geocoder.reverse({ latitude, longitude });

  // Only successes are cached. Caching a null would turn a momentary outage into
  // a permanently blank address for that place.
  if (address !== null) {
    await GeocodeCache.updateOne({ key }, { $setOnInsert: { key, address } }, { upsert: true });
  }

  return { address, attribution: geocoder.attribution };
};
