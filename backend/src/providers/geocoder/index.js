import { nominatimGeocoder } from './nominatim.js';

/**
 * The app always calls our API and never the geocoder directly, so the provider
 * can be replaced here without a mobile release.
 */
export const geocoder = nominatimGeocoder;
