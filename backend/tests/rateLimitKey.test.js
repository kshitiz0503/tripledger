import { describe, expect, it } from 'vitest';
import { isPhotoFileRequest, userOrIpKey } from '../src/middleware/rateLimit.js';
import { api, bearer, registerUser } from './helpers/api.js';

/**
 * API_GAPS.md B2: the limiter used to run before anything set `req.user`, so it
 * always counted by IP and everyone sharing a hotel's Wi-Fi shared one
 * allowance. `identify` now runs first. These pin the two halves of the fix.
 */
describe('request limit keys (PLAN.md §4)', () => {
  it('counts a signed-in caller by user, not by IP', () => {
    const signedIn = { user: { id: '665f00000000000000000001' }, ip: '203.0.113.7' };
    const anonymous = { ip: '203.0.113.7' };

    expect(userOrIpKey(signedIn)).toBe('665f00000000000000000001');
    expect(userOrIpKey(anonymous)).not.toBe(userOrIpKey(signedIn));
    expect(userOrIpKey(anonymous)).toContain('203.0.113.7');
  });

  it('gives two users on one IP separate allowances', () => {
    const ip = '198.51.100.4';
    const first = userOrIpKey({ user: { id: 'aaaaaaaaaaaaaaaaaaaaaaa1' }, ip });
    const second = userOrIpKey({ user: { id: 'aaaaaaaaaaaaaaaaaaaaaaa2' }, ip });

    expect(first).not.toBe(second);
  });

  it.each([
    ['/api/v1/attachments/665f00000000000000000001/file', true],
    ['/api/v1/attachments/665f00000000000000000001/url', false],
    ['/api/v1/trips', false],
    ['/api/v1/attachments/not-an-id/file', false],
  ])('treats %s as exempt=%s', (path, exempt) => {
    expect(isPhotoFileRequest({ path })).toBe(exempt);
  });
});

describe('identify middleware', () => {
  it('fills in the caller without granting anything', async () => {
    const account = await registerUser();

    // A valid token still works on a private route.
    const allowed = await api().get('/api/v1/users/me').set(bearer(account.accessToken));
    expect(allowed.status).toBe(200);

    // And an absent or broken one is still refused, even though `identify`
    // never throws.
    expect((await api().get('/api/v1/users/me')).status).toBe(401);
    expect((await api().get('/api/v1/users/me').set(bearer('not-a-jwt'))).status).toBe(401);
  });

  it('leaves public routes reachable', async () => {
    expect((await api().get('/api/v1/health')).status).toBe(200);
  });
});
