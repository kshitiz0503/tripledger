import { describe, expect, it } from 'vitest';
import { api, bearer, createTrip, registerUser, tripWithMembers } from './helpers/api.js';

const members = (account, tripId) =>
  api().get(`/api/v1/trips/${tripId}/members`).set(bearer(account.accessToken));

describe('GET /trips/:tripId/members (endpoint 17)', () => {
  it('lists everyone in the trip with their role', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const friend = await registerUser({ name: 'Sagar' });
    const trip = await tripWithMembers(admin, [friend]);

    const response = await members(admin, trip.id);

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual([
      {
        userId: admin.id,
        name: 'Kshitiz',
        role: 'admin',
        status: 'active',
        joinedAt: expect.any(String),
      },
      {
        userId: friend.id,
        name: 'Sagar',
        role: 'member',
        status: 'active',
        joinedAt: expect.any(String),
      },
    ]);
  });

  it('keeps a member who left, with their history intact', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(admin.accessToken));

    const response = await members(admin, trip.id);
    expect(response.body.data.map((member) => member.status)).toEqual(['active', 'left']);
  });
});

describe('POST /trips/:tripId/members (endpoint 18)', () => {
  it('adds someone from an earlier trip', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const friend = await registerUser({ name: 'Sagar' });
    await tripWithMembers(admin, [friend]);

    const second = await createTrip(admin, { name: 'Goa Trip' });
    const response = await api()
      .post(`/api/v1/trips/${second.id}/members`)
      .set(bearer(admin.accessToken))
      .send({ userId: friend.id });

    expect(response.status).toBe(201);
    expect(response.body.data).toMatchObject({ userId: friend.id, name: 'Sagar', role: 'member' });
  });

  it('refuses a stranger with 404, so no account can be probed', async () => {
    const admin = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(admin);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/members`)
      .set(bearer(admin.accessToken))
      .send({ userId: stranger.id });

    expect(response.status).toBe(404);
    expect(response.body.error.code).toBe('NOT_FOUND');
  });

  it('reports someone who is already in the trip', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/members`)
      .set(bearer(admin.accessToken))
      .send({ userId: friend.id });

    expect(response.status).toBe(409);
    expect(response.body.error.code).toBe('CONFLICT');
  });

  it('is admin-only', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const other = await registerUser();
    const trip = await tripWithMembers(admin, [friend, other]);
    const second = await createTrip(friend, { name: 'Friend trip' });
    await api()
      .post(`/api/v1/trips/${second.id}/members`)
      .set(bearer(friend.accessToken))
      .send({ userId: other.id });

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/members`)
      .set(bearer(friend.accessToken))
      .send({ userId: other.id });

    expect(response.status).toBe(403);
  });
});

describe('PATCH /trips/:tripId/members/:userId (endpoint 19)', () => {
  it('promotes a member to admin', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(admin.accessToken))
      .send({ role: 'admin' });

    expect(response.status).toBe(200);
    expect(response.body.data.role).toBe('admin');
  });

  it('never lets the last admin step down', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}/members/${admin.id}`)
      .set(bearer(admin.accessToken))
      .send({ role: 'member' });

    expect(response.status).toBe(409);
    expect(response.body.error.code).toBe('CONFLICT');

    const after = await members(admin, trip.id);
    expect(after.body.data.filter((member) => member.role === 'admin')).toHaveLength(1);
  });

  it('lets an admin step down once someone else is an admin', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    await api()
      .patch(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(admin.accessToken))
      .send({ role: 'admin' });

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}/members/${admin.id}`)
      .set(bearer(admin.accessToken))
      .send({ role: 'member' });

    expect(response.status).toBe(200);
  });

  it('refuses a role outside the fixed list', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(admin.accessToken))
      .send({ role: 'owner' });

    expect(response.status).toBe(400);
  });

  it('is admin-only', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(friend.accessToken))
      .send({ role: 'admin' });

    expect(response.status).toBe(403);
  });
});

describe('DELETE /trips/:tripId/members/:userId (endpoint 20)', () => {
  it('lets an admin remove anyone', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .delete(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(204);
  });

  it('lets a member leave on their own', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .delete(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(friend.accessToken));

    expect(response.status).toBe(204);
  });

  it('stops a member removing somebody else', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const other = await registerUser();
    const trip = await tripWithMembers(admin, [friend, other]);

    const response = await api()
      .delete(`/api/v1/trips/${trip.id}/members/${other.id}`)
      .set(bearer(friend.accessToken));

    expect(response.status).toBe(403);
  });

  it('never lets the last admin leave', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .delete(`/api/v1/trips/${trip.id}/members/${admin.id}`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(409);
  });

  it('answers 404 for somebody who is not in the trip', async () => {
    const admin = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(admin);

    const response = await api()
      .delete(`/api/v1/trips/${trip.id}/members/${stranger.id}`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(404);
  });
});

describe('GET /users/me/contacts (endpoint 10)', () => {
  it('returns people from my earlier trips, by name', async () => {
    const me = await registerUser({ name: 'Kshitiz' });
    const sagar = await registerUser({ name: 'Sagar' });
    const aman = await registerUser({ name: 'Aman' });
    await tripWithMembers(me, [sagar, aman]);

    const response = await api().get('/api/v1/users/me/contacts').set(bearer(me.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual([
      { id: aman.id, name: 'Aman' },
      { id: sagar.id, name: 'Sagar' },
    ]);
  });

  it('leaves out people already in the trip being filled', async () => {
    const me = await registerUser({ name: 'Kshitiz' });
    const sagar = await registerUser({ name: 'Sagar' });
    const aman = await registerUser({ name: 'Aman' });
    const first = await tripWithMembers(me, [sagar, aman]);

    const response = await api()
      .get(`/api/v1/users/me/contacts?excludeTripId=${first.id}`)
      .set(bearer(me.accessToken));

    expect(response.body.data).toEqual([]);
  });

  it('is empty for someone with no shared trips', async () => {
    const loner = await registerUser();
    await createTrip(loner);

    const response = await api().get('/api/v1/users/me/contacts').set(bearer(loner.accessToken));
    expect(response.body.data).toEqual([]);
  });

  it('needs a token', async () => {
    expect((await api().get('/api/v1/users/me/contacts')).status).toBe(401);
  });
});
