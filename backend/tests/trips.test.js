import { describe, expect, it } from 'vitest';
import { TripMember } from '../src/modules/members/member.model.js';
import { Trip } from '../src/modules/trips/trip.model.js';
import {
  api,
  bearer,
  createTrip,
  registerUser,
  TRIP_INPUT,
  tripWithMembers,
} from './helpers/api.js';

describe('POST /trips (endpoint 12)', () => {
  it('creates the trip and makes the creator its admin', async () => {
    const account = await registerUser({ name: 'Kshitiz' });

    const response = await api()
      .post('/api/v1/trips')
      .set(bearer(account.accessToken))
      .send(TRIP_INPUT);

    expect(response.status).toBe(201);
    expect(response.body.data).toMatchObject({
      name: 'Manali Trip 2026',
      destination: 'Manali, Himachal Pradesh',
      startDate: '2026-12-26',
      endDate: '2026-12-29',
      currency: 'INR',
      requirePayerConfirmation: false,
      status: 'active',
      memberCount: 1,
      expenseCount: 0,
      totalSpent: 0,
      myRole: 'admin',
      myNet: 0,
      latestExpenses: [],
    });
    expect(response.body.data.members).toEqual([
      {
        userId: account.id,
        name: 'Kshitiz',
        role: 'admin',
        status: 'active',
        joinedAt: expect.any(String),
      },
    ]);
  });

  it('writes the trip and its admin together, or neither', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    expect(await Trip.countDocuments({})).toBe(1);
    expect(await TripMember.countDocuments({ tripId: trip.id, role: 'admin' })).toBe(1);
  });

  it('refuses an end date before the start date', async () => {
    const account = await registerUser();

    const response = await api()
      .post('/api/v1/trips')
      .set(bearer(account.accessToken))
      .send({ ...TRIP_INPUT, endDate: '2026-12-25' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('endDate');
  });

  it('refuses unknown fields', async () => {
    const account = await registerUser();

    const response = await api()
      .post('/api/v1/trips')
      .set(bearer(account.accessToken))
      .send({ ...TRIP_INPUT, ownerId: account.id });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toEqual({ ownerId: 'Unexpected field.' });
  });

  it('needs a token', async () => {
    const response = await api().post('/api/v1/trips').send(TRIP_INPUT);
    expect(response.status).toBe(401);
  });
});

describe('GET /trips (endpoint 13)', () => {
  it('returns my trips with their member counts', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    await tripWithMembers(admin, [friend]);

    const response = await api().get('/api/v1/trips').set(bearer(admin.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data).toHaveLength(1);
    expect(response.body.data[0]).toMatchObject({ memberCount: 2, totalSpent: 0 });
  });

  it('never returns a trip I am not in', async () => {
    const owner = await registerUser();
    await createTrip(owner);
    const stranger = await registerUser();

    const response = await api().get('/api/v1/trips').set(bearer(stranger.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual([]);
  });

  it('works out past and archived from the dates, filtered by status', async () => {
    const account = await registerUser();
    await createTrip(account, { startDate: '2026-11-14', endDate: '2026-11-16' });
    const current = await createTrip(account);
    await api().delete(`/api/v1/trips/${current.id}`).set(bearer(account.accessToken));
    await createTrip(account, { name: 'Still running' });

    const statuses = async (status) => {
      const response = await api()
        .get(`/api/v1/trips?status=${status}`)
        .set(bearer(account.accessToken));
      expect(response.status).toBe(200);
      return response.body.data.map((trip) => trip.name);
    };

    expect(await statuses('past')).toEqual(['Manali Trip 2026']);
    expect(await statuses('archived')).toEqual(['Manali Trip 2026']);
    expect(await statuses('active')).toEqual(['Still running']);
  });

  it('refuses an unknown status filter', async () => {
    const account = await registerUser();
    const response = await api().get('/api/v1/trips?status=nope').set(bearer(account.accessToken));
    expect(response.status).toBe(400);
  });

  it('needs a token', async () => {
    expect((await api().get('/api/v1/trips')).status).toBe(401);
  });
});

describe('GET /trips/:tripId (endpoint 14)', () => {
  it('returns the dashboard for a member', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const friend = await registerUser({ name: 'Sagar' });
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(friend.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.myRole).toBe('member');
    expect(response.body.data.members.map((member) => member.name)).toEqual(['Kshitiz', 'Sagar']);
  });

  it('refuses a malformed id before it reaches the database', async () => {
    const account = await registerUser();
    const response = await api().get('/api/v1/trips/not-an-id').set(bearer(account.accessToken));
    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
  });
});

describe('PATCH /trips/:tripId (endpoint 15)', () => {
  it('lets an admin edit the trip and its rules', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set(bearer(admin.accessToken))
      .send({ name: 'Manali again', requirePayerConfirmation: true });

    expect(response.status).toBe(200);
    expect(response.body.data).toMatchObject({
      name: 'Manali again',
      requirePayerConfirmation: true,
    });
  });

  it('refuses an end date that would fall before the stored start date', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set(bearer(admin.accessToken))
      .send({ endDate: '2026-12-01' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('endDate');
  });

  it('gives a plain member 403, because the trip is not hidden from them', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set(bearer(friend.accessToken))
      .send({ name: 'Hijacked' });

    expect(response.status).toBe(403);
    expect(response.body.error.code).toBe('FORBIDDEN');
  });
});

describe('DELETE /trips/:tripId (endpoint 16)', () => {
  it('archives the trip without deleting anything', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    const response = await api().delete(`/api/v1/trips/${trip.id}`).set(bearer(admin.accessToken));

    expect(response.status).toBe(204);

    const after = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(admin.accessToken));
    expect(after.body.data.status).toBe('archived');
    expect(await Trip.countDocuments({})).toBe(1);
  });

  it('is admin-only', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const response = await api().delete(`/api/v1/trips/${trip.id}`).set(bearer(friend.accessToken));

    expect(response.status).toBe(403);
  });
});

describe('tripAccess (PLAN.md §4)', () => {
  const someId = '665f00000000000000000001';

  // Each body is valid for its own route, so a 400 can never stand in for the
  // 404 these assertions are about.
  const routes = (tripId) => [
    ['get', `/api/v1/trips/${tripId}`, undefined],
    ['patch', `/api/v1/trips/${tripId}`, { name: 'Hijacked' }],
    ['delete', `/api/v1/trips/${tripId}`, undefined],
    ['get', `/api/v1/trips/${tripId}/members`, undefined],
    ['post', `/api/v1/trips/${tripId}/members`, { userId: someId }],
    ['patch', `/api/v1/trips/${tripId}/members/${someId}`, { role: 'member' }],
    ['delete', `/api/v1/trips/${tripId}/members/${someId}`, undefined],
    ['get', `/api/v1/trips/${tripId}/invites`, undefined],
    ['post', `/api/v1/trips/${tripId}/invites`, {}],
    ['delete', `/api/v1/trips/${tripId}/invites/${someId}`, undefined],
  ];

  it('answers 404 and never 403 on every trip route for a non-member', async () => {
    const owner = await registerUser();
    const trip = await createTrip(owner);
    const stranger = await registerUser();

    for (const [method, url, body] of routes(trip.id)) {
      const response = await api()[method](url).set(bearer(stranger.accessToken)).send(body);

      expect({ method, url, status: response.status }).toEqual({
        method,
        url,
        status: 404,
      });
      expect(response.body.error.code).toBe('NOT_FOUND');
    }
  });

  it('answers 404 for a trip that does not exist', async () => {
    const account = await registerUser();
    const response = await api()
      .get('/api/v1/trips/665f00000000000000000099')
      .set(bearer(account.accessToken));

    expect(response.status).toBe(404);
  });

  it('answers 401 before it ever looks at membership', async () => {
    const owner = await registerUser();
    const trip = await createTrip(owner);

    for (const [method, url, body] of routes(trip.id)) {
      const response = await api()[method](url).send(body);
      expect({ method, url, status: response.status }).toEqual({ method, url, status: 401 });
    }
  });

  it('shuts a removed member out of the trip', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(friend.accessToken));

    const response = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(friend.accessToken));
    expect(response.status).toBe(404);
  });
});
