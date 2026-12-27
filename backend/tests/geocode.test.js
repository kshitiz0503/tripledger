import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { GeocodeCache } from '../src/modules/geocode/geocodeCache.model.js';
import { api, bearer, registerUser } from './helpers/api.js';

const ATTRIBUTION = '© OpenStreetMap contributors';

const respondWith = (displayName) =>
  vi.fn(async () => ({
    ok: true,
    status: 200,
    json: async () => ({ display_name: displayName }),
  }));

const lookup = (account, query) =>
  api().get(`/api/v1/geocode/reverse?${query}`).set(bearer(account.accessToken));

describe('GET /geocode/reverse (endpoint 54)', () => {
  beforeEach(() => {
    vi.useRealTimers();
  });

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('turns coordinates into an address, with the credit line', async () => {
    const account = await registerUser();
    vi.stubGlobal('fetch', respondWith('Old Manali, Himachal Pradesh'));

    const response = await lookup(account, 'latitude=32.2396&longitude=77.1887');

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual({
      address: 'Old Manali, Himachal Pradesh',
      attribution: ATTRIBUTION,
    });
  });

  it('identifies the app to the provider, as the public service requires', async () => {
    const account = await registerUser();
    const fetchMock = respondWith('Mall Road, Manali');
    vi.stubGlobal('fetch', fetchMock);

    await lookup(account, 'latitude=32.2432&longitude=77.1892');

    const [url, options] = fetchMock.mock.calls[0];
    expect(String(url)).toContain('/reverse');
    expect(options.headers['User-Agent']).toBe('trip-expense-tracker-tests/1.0');
    expect(options.signal).toBeInstanceOf(AbortSignal);
  });

  it('answers a nearby lookup from the cache instead of the provider', async () => {
    const account = await registerUser();
    const fetchMock = respondWith('Solang Valley');
    vi.stubGlobal('fetch', fetchMock);

    const first = await lookup(account, 'latitude=32.31660&longitude=77.15710');
    // Inside the 4-decimal rounding, so about 11 m away: the same cache key.
    const second = await lookup(account, 'latitude=32.316604&longitude=77.157103');

    expect(first.body.data.address).toBe('Solang Valley');
    expect(second.body.data.address).toBe('Solang Valley');
    expect(fetchMock).toHaveBeenCalledTimes(1);
    expect(await GeocodeCache.countDocuments({})).toBe(1);
  });

  it('answers 200 with no address when the provider fails', async () => {
    const account = await registerUser();
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => {
        throw new Error('socket hang up');
      }),
    );

    const response = await lookup(account, 'latitude=31.9579&longitude=77.1095');

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual({ address: null, attribution: ATTRIBUTION });
  });

  it('answers 200 with no address when the provider refuses', async () => {
    const account = await registerUser();
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => ({ ok: false, status: 429, json: async () => ({}) })),
    );

    const response = await lookup(account, 'latitude=31.9579&longitude=77.1095');

    expect(response.body.data.address).toBeNull();
  });

  it('never caches a failure, so the next lookup tries again', async () => {
    const account = await registerUser();
    const failing = vi.fn(async () => {
      throw new Error('down');
    });
    vi.stubGlobal('fetch', failing);

    await lookup(account, 'latitude=32.2530&longitude=77.1780');
    expect(await GeocodeCache.countDocuments({})).toBe(0);

    vi.stubGlobal('fetch', respondWith('Old Manali'));
    const retry = await lookup(account, 'latitude=32.2530&longitude=77.1780');

    expect(retry.body.data.address).toBe('Old Manali');
  });

  it('sends at most one request a second for the whole app', async () => {
    const account = await registerUser();
    const sentAt = [];
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => {
        sentAt.push(Date.now());
        return { ok: true, status: 200, json: async () => ({ display_name: 'Kullu' }) };
      }),
    );

    await Promise.all([
      lookup(account, 'latitude=31.1000&longitude=77.1000'),
      lookup(account, 'latitude=31.2000&longitude=77.2000'),
    ]);

    expect(sentAt).toHaveLength(2);
    expect(sentAt[1] - sentAt[0]).toBeGreaterThanOrEqual(995);
  }, 20_000);

  it.each([
    ['no coordinates', ''],
    ['only a latitude', 'latitude=32.2396'],
    ['a latitude out of range', 'latitude=132&longitude=77'],
    ['a longitude out of range', 'latitude=32&longitude=777'],
    ['text instead of numbers', 'latitude=north&longitude=east'],
    ['an unknown parameter', 'latitude=32&longitude=77&zoom=18'],
  ])('refuses %s', async (_label, query) => {
    const account = await registerUser();

    const response = await lookup(account, query);

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
  });

  it('needs a token', async () => {
    const response = await api().get('/api/v1/geocode/reverse?latitude=32&longitude=77');
    expect(response.status).toBe(401);
  });
});
