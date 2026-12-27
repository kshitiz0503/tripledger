import { describe, expect, it } from 'vitest';
import { Session } from '../src/modules/auth/session.model.js';
import { api, bearer, DEFAULT_PASSWORD, registerUser } from './helpers/api.js';

describe('GET /users/me (endpoint 7)', () => {
  it('returns the profile and preferences', async () => {
    const account = await registerUser({ name: 'Kshitiz', email: 'me@example.com' });

    const response = await api().get('/api/v1/users/me').set(bearer(account.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual({
      id: account.id,
      name: 'Kshitiz',
      email: 'me@example.com',
      phone: null,
      preferences: { pushEnabled: true, askLocation: true, currency: 'INR' },
    });
  });

  it('needs a token', async () => {
    const response = await api().get('/api/v1/users/me');
    expect(response.status).toBe(401);
  });
});

describe('PATCH /users/me (endpoint 8)', () => {
  it('updates the name and preferences', async () => {
    const account = await registerUser();

    const response = await api()
      .patch('/api/v1/users/me')
      .set(bearer(account.accessToken))
      .send({ name: 'Renamed', preferences: { pushEnabled: false, currency: 'USD' } });

    expect(response.status).toBe(200);
    expect(response.body.data.name).toBe('Renamed');
    expect(response.body.data.preferences).toEqual({
      pushEnabled: false,
      askLocation: true,
      currency: 'USD',
    });
  });

  it('refuses unknown fields', async () => {
    const account = await registerUser();

    const response = await api()
      .patch('/api/v1/users/me')
      .set(bearer(account.accessToken))
      .send({ email: 'changed@example.com' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toEqual({ email: 'Unexpected field.' });
  });

  it('refuses an unknown preference key', async () => {
    const account = await registerUser();

    const response = await api()
      .patch('/api/v1/users/me')
      .set(bearer(account.accessToken))
      .send({ preferences: { theme: 'dark' } });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toEqual({ 'preferences.theme': 'Unexpected field.' });
  });

  it('needs a token', async () => {
    const response = await api().patch('/api/v1/users/me').send({ name: 'Nope' });
    expect(response.status).toBe(401);
  });
});

describe('PATCH /users/me/password (endpoint 9)', () => {
  it('changes the password and ends the other sessions', async () => {
    const account = await registerUser({ email: 'pw@example.com' });
    const otherDevice = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'pw@example.com', password: DEFAULT_PASSWORD });

    expect(await Session.countDocuments({ userId: account.id })).toBe(2);

    const response = await api()
      .patch('/api/v1/users/me/password')
      .set(bearer(account.accessToken))
      .send({ currentPassword: DEFAULT_PASSWORD, newPassword: 'a-brand-new-password' });

    expect(response.status).toBe(204);

    // The session that asked for the change survives; the other one does not.
    const otherStillWorks = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: otherDevice.body.data.refreshToken });
    expect(otherStillWorks.status).toBe(401);

    const thisOneStillWorks = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: account.refreshToken });
    expect(thisOneStillWorks.status).toBe(200);
  });

  it('signs in with the new password and not the old one', async () => {
    const account = await registerUser({ email: 'rotate@example.com' });

    await api()
      .patch('/api/v1/users/me/password')
      .set(bearer(account.accessToken))
      .send({ currentPassword: DEFAULT_PASSWORD, newPassword: 'a-brand-new-password' });

    const withOld = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'rotate@example.com', password: DEFAULT_PASSWORD });
    expect(withOld.status).toBe(401);

    const withNew = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: 'rotate@example.com', password: 'a-brand-new-password' });
    expect(withNew.status).toBe(200);
  });

  it('refuses a wrong current password', async () => {
    const account = await registerUser();

    const response = await api()
      .patch('/api/v1/users/me/password')
      .set(bearer(account.accessToken))
      .send({ currentPassword: 'wrong-one', newPassword: 'a-brand-new-password' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toEqual({ currentPassword: 'Incorrect password.' });
  });

  it('refuses a new password that is too short', async () => {
    const account = await registerUser();

    const response = await api()
      .patch('/api/v1/users/me/password')
      .set(bearer(account.accessToken))
      .send({ currentPassword: DEFAULT_PASSWORD, newPassword: 'short' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('newPassword');
  });

  it('needs a token', async () => {
    const response = await api()
      .patch('/api/v1/users/me/password')
      .send({ currentPassword: DEFAULT_PASSWORD, newPassword: 'a-brand-new-password' });
    expect(response.status).toBe(401);
  });
});
