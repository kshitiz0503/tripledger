import { describe, expect, it } from 'vitest';
import { Session } from '../src/modules/auth/session.model.js';
import { api, bearer, DEFAULT_PASSWORD, registerUser } from './helpers/api.js';

const base64url = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');

describe('POST /auth/register (endpoint 1)', () => {
  it('creates an account and returns a token pair', async () => {
    const response = await api().post('/api/v1/auth/register').send({
      name: 'Kshitiz',
      email: 'kshitiz@example.com',
      phone: '+919000000001',
      password: DEFAULT_PASSWORD,
    });

    expect(response.status).toBe(201);
    expect(response.body.data.user).toEqual({
      id: expect.stringMatching(/^[0-9a-f]{24}$/),
      name: 'Kshitiz',
      email: 'kshitiz@example.com',
    });
    expect(response.body.data.accessToken).toEqual(expect.any(String));
    expect(response.body.data.refreshToken).toEqual(expect.any(String));
  });

  it('never returns the password or its hash', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ name: 'Sagar', email: 'sagar@example.com', password: DEFAULT_PASSWORD });

    expect(JSON.stringify(response.body)).not.toContain('passwordHash');
    expect(JSON.stringify(response.body)).not.toContain(DEFAULT_PASSWORD);
    expect(JSON.stringify(response.body)).not.toContain('argon2');
  });

  it('accepts a phone number on its own', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ name: 'Mohit', phone: '+919000000002', password: DEFAULT_PASSWORD });

    expect(response.status).toBe(201);
    expect(response.body.data.user.email).toBeNull();
  });

  it('needs an email or a phone number', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ name: 'Nobody', password: DEFAULT_PASSWORD });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(response.body.error.fields).toHaveProperty('email');
  });

  it('needs at least 8 password characters', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ name: 'Short', email: 'short@example.com', password: 'abc' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields.password).toContain('8');
  });

  it('refuses unknown fields instead of dropping them', async () => {
    const response = await api().post('/api/v1/auth/register').send({
      name: 'Sneaky',
      email: 'sneaky@example.com',
      password: DEFAULT_PASSWORD,
      role: 'admin',
    });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toEqual({ role: 'Unexpected field.' });
  });

  it('refuses an injected Mongo operator', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ name: 'Injector', email: { $gt: '' }, password: DEFAULT_PASSWORD });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
  });

  it('reports an email that is already registered', async () => {
    await registerUser({ email: 'taken@example.com' });
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ name: 'Second', email: 'taken@example.com', password: DEFAULT_PASSWORD });

    expect(response.status).toBe(409);
    expect(response.body.error.code).toBe('CONFLICT');
  });
});

describe('POST /auth/login (endpoint 2)', () => {
  it('signs in with an email', async () => {
    const account = await registerUser({ email: 'login@example.com' });

    const response = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'login@example.com', password: account.password });

    expect(response.status).toBe(200);
    expect(response.body.data.user.id).toBe(account.id);
  });

  it('signs in with a phone number', async () => {
    const account = await registerUser({ phone: '+919000000003' });

    const response = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: '+919000000003', password: account.password });

    expect(response.status).toBe(200);
    expect(response.body.data.user.id).toBe(account.id);
  });

  it('treats the email as case-insensitive', async () => {
    const account = await registerUser({ email: 'mixed@example.com' });

    const response = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'MIXED@Example.COM', password: account.password });

    expect(response.status).toBe(200);
  });

  it('answers a wrong password and an unknown account identically', async () => {
    await registerUser({ email: 'real@example.com' });

    const wrongPassword = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'real@example.com', password: 'not-the-right-password' });

    const unknownAccount = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'ghost@example.com', password: 'not-the-right-password' });

    expect(wrongPassword.status).toBe(401);
    expect(unknownAccount.status).toBe(401);
    expect(JSON.stringify(wrongPassword.body)).toBe(JSON.stringify(unknownAccount.body));
  });
});

describe('POST /auth/refresh (endpoint 3)', () => {
  it('returns a new pair and retires the old refresh token', async () => {
    const account = await registerUser();

    const rotated = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: account.refreshToken });

    expect(rotated.status).toBe(200);
    expect(rotated.body.data.refreshToken).not.toBe(account.refreshToken);
    expect(rotated.body.data.accessToken).toEqual(expect.any(String));

    const reuse = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: account.refreshToken });

    expect(reuse.status).toBe(401);
  });

  it('kills the whole session family when a used token is replayed', async () => {
    const account = await registerUser();

    const first = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: account.refreshToken });
    const liveToken = first.body.data.refreshToken;

    const replay = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: account.refreshToken });
    expect(replay.status).toBe(401);

    // The token handed out before the replay must now be dead too.
    const afterReplay = await api().post('/api/v1/auth/refresh').send({ refreshToken: liveToken });
    expect(afterReplay.status).toBe(401);

    expect(await Session.countDocuments({ userId: account.id })).toBe(0);
  });

  it('refuses a token that was never issued', async () => {
    const response = await api().post('/api/v1/auth/refresh').send({ refreshToken: 'made-up' });
    expect(response.status).toBe(401);
    expect(response.body.error.code).toBe('UNAUTHENTICATED');
  });

  it('leaves other logins of the same user alone', async () => {
    const account = await registerUser({ email: 'twodevices@example.com' });
    const second = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'twodevices@example.com', password: account.password });

    await api().post('/api/v1/auth/refresh').send({ refreshToken: account.refreshToken });

    const other = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: second.body.data.refreshToken });

    expect(other.status).toBe(200);
  });
});

describe('POST /auth/logout (endpoint 4)', () => {
  it('ends the session and needs a token of its own', async () => {
    const account = await registerUser();

    const unauthenticated = await api()
      .post('/api/v1/auth/logout')
      .send({ refreshToken: account.refreshToken });
    expect(unauthenticated.status).toBe(401);

    const response = await api()
      .post('/api/v1/auth/logout')
      .set(bearer(account.accessToken))
      .send({ refreshToken: account.refreshToken });

    expect(response.status).toBe(204);
    expect(response.body).toEqual({});

    const afterLogout = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: account.refreshToken });
    expect(afterLogout.status).toBe(401);
  });

  it('will not end a session belonging to someone else', async () => {
    const victim = await registerUser();
    const attacker = await registerUser();

    const response = await api()
      .post('/api/v1/auth/logout')
      .set(bearer(attacker.accessToken))
      .send({ refreshToken: victim.refreshToken });

    expect(response.status).toBe(204);
    expect(await Session.countDocuments({ userId: victim.id })).toBe(1);
  });
});

describe('authenticate middleware', () => {
  it.each([
    ['no header', undefined],
    ['the wrong scheme', 'Basic abcdef'],
    ['a malformed token', 'Bearer not-a-jwt'],
    [
      'a token signed with another secret',
      `Bearer ${base64url({ alg: 'HS256', typ: 'JWT' })}.${base64url({ sub: 'x', sid: 'y' })}.forged`,
    ],
    [
      'an unsigned token',
      `Bearer ${base64url({ alg: 'none', typ: 'JWT' })}.${base64url({ sub: '665f00000000000000000001', sid: '665f00000000000000000002' })}.`,
    ],
  ])('refuses a request with %s', async (_label, header) => {
    const pending = api().get('/api/v1/users/me');
    const response = await (header ? pending.set('Authorization', header) : pending);

    expect(response.status).toBe(401);
    expect(response.body.error.code).toBe('UNAUTHENTICATED');
  });

  it('accepts a freshly issued access token', async () => {
    const account = await registerUser();
    const response = await api().get('/api/v1/users/me').set(bearer(account.accessToken));
    expect(response.status).toBe(200);
  });
});
