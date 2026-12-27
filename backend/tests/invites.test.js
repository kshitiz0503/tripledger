import { describe, expect, it } from 'vitest';
import { Invite } from '../src/modules/invites/invite.model.js';
import { api, bearer, createInvite, createTrip, registerUser } from './helpers/api.js';

describe('POST /trips/:tripId/invites (endpoint 21)', () => {
  it('returns the code, the join url and an expiry', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/invites`)
      .set(bearer(admin.accessToken))
      .send({ expiresInDays: 7, maxUses: 20 });

    expect(response.status).toBe(201);
    expect(response.body.data).toMatchObject({
      id: expect.stringMatching(/^[0-9a-f]{24}$/),
      code: expect.stringMatching(/^[0-9A-Za-z]{10}$/),
      uses: 0,
      maxUses: 20,
    });
    expect(response.body.data.url).toBe(`https://trips.test/join/${response.body.data.code}`);
  });

  it('works with no body at all', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/invites`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(201);
    expect(response.body.data.maxUses).toBe(20);
  });

  it('refuses an expiry beyond the allowed window', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/invites`)
      .set(bearer(admin.accessToken))
      .send({ expiresInDays: 9999 });

    expect(response.status).toBe(400);
  });
});

describe('GET /trips/:tripId/invites (endpoint 22)', () => {
  it('lists only invites that can still be used', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const usable = await createInvite(admin, trip.id);
    const spent = await createInvite(admin, trip.id, { maxUses: 1 });
    await Invite.updateOne({ _id: spent.id }, { $set: { uses: 1 } });
    const expired = await createInvite(admin, trip.id);
    await Invite.updateOne(
      { _id: expired.id },
      { $set: { expiresAt: new Date(Date.now() - 1000) } },
    );

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/invites`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.map((invite) => invite.id)).toEqual([usable.id]);
  });
});

describe('DELETE /trips/:tripId/invites/:inviteId (endpoint 23)', () => {
  it('revokes the invite so it can no longer be previewed', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id);

    const response = await api()
      .delete(`/api/v1/trips/${trip.id}/invites/${invite.id}`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(204);

    const preview = await api().get(`/api/v1/invites/${invite.code}`);
    expect(preview.status).toBe(410);
    expect(preview.body.error.code).toBe('INVITE_EXPIRED');
  });

  it('will not revoke an invite belonging to another trip', async () => {
    const admin = await registerUser();
    const mine = await createTrip(admin);
    const other = await createTrip(admin, { name: 'Other trip' });
    const invite = await createInvite(admin, other.id);

    const response = await api()
      .delete(`/api/v1/trips/${mine.id}/invites/${invite.id}`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(404);
  });
});

describe('GET /invites/:code (endpoint 24, public)', () => {
  it('shows the trip without expenses or contact details', async () => {
    const admin = await registerUser({ name: 'Kshitiz', email: 'host@example.com' });
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id);

    const response = await api().get(`/api/v1/invites/${invite.code}`);

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual({
      tripName: 'Manali Trip 2026',
      destination: 'Manali, Himachal Pradesh',
      startDate: '2026-12-26',
      endDate: '2026-12-29',
      invitedBy: 'Kshitiz',
      memberCount: 1,
      cover: null,
    });
    expect(JSON.stringify(response.body)).not.toContain('host@example.com');
  });

  it('answers 404 for a code that was never issued', async () => {
    const response = await api().get('/api/v1/invites/aaaaaaaaaa');
    expect(response.status).toBe(404);
  });

  it('refuses a code shaped like a query operator', async () => {
    const response = await api().get('/api/v1/invites/%7B%22%24gt%22%3A%22%22%7D');
    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
  });
});

describe('POST /invites/:code/accept (endpoint 25)', () => {
  it('lets a second user join and returns the trip', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const joiner = await registerUser({ name: 'Sagar' });
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id);

    const response = await api()
      .post(`/api/v1/invites/${invite.code}/accept`)
      .set(bearer(joiner.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data).toMatchObject({
      id: trip.id,
      name: 'Manali Trip 2026',
      memberCount: 2,
      myRole: 'member',
    });

    const dashboard = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(joiner.accessToken));
    expect(dashboard.status).toBe(200);
  });

  it('counts the use', async () => {
    const admin = await registerUser();
    const joiner = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id);

    await api().post(`/api/v1/invites/${invite.code}/accept`).set(bearer(joiner.accessToken));

    expect((await Invite.findById(invite.id)).uses).toBe(1);
  });

  it('reports someone who is already a member', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id);

    const response = await api()
      .post(`/api/v1/invites/${invite.code}/accept`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(409);
    expect(response.body.error.code).toBe('CONFLICT');
  });

  it('makes a former member active again', async () => {
    const admin = await registerUser();
    const joiner = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id, { maxUses: 5 });

    await api().post(`/api/v1/invites/${invite.code}/accept`).set(bearer(joiner.accessToken));
    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${joiner.id}`)
      .set(bearer(joiner.accessToken));

    const rejoin = await api()
      .post(`/api/v1/invites/${invite.code}/accept`)
      .set(bearer(joiner.accessToken));

    expect(rejoin.status).toBe(200);

    const members = await api()
      .get(`/api/v1/trips/${trip.id}/members`)
      .set(bearer(admin.accessToken));
    expect(members.body.data.map((member) => member.status)).toEqual(['active', 'active']);
  });

  it('refuses an expired invite with 410', async () => {
    const admin = await registerUser();
    const joiner = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id);
    await Invite.updateOne(
      { _id: invite.id },
      { $set: { expiresAt: new Date(Date.now() - 1000) } },
    );

    const response = await api()
      .post(`/api/v1/invites/${invite.code}/accept`)
      .set(bearer(joiner.accessToken));

    expect(response.status).toBe(410);
    expect(response.body.error.code).toBe('INVITE_EXPIRED');
  });

  it('refuses an invite that has run out of uses', async () => {
    const admin = await registerUser();
    const first = await registerUser();
    const second = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id, { maxUses: 1 });

    const ok = await api()
      .post(`/api/v1/invites/${invite.code}/accept`)
      .set(bearer(first.accessToken));
    expect(ok.status).toBe(200);

    const response = await api()
      .post(`/api/v1/invites/${invite.code}/accept`)
      .set(bearer(second.accessToken));

    expect(response.status).toBe(410);
  });

  it('lets only one of two simultaneous joins take the last use', async () => {
    const admin = await registerUser();
    const first = await registerUser();
    const second = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id, { maxUses: 1 });

    const results = await Promise.all([
      api().post(`/api/v1/invites/${invite.code}/accept`).set(bearer(first.accessToken)),
      api().post(`/api/v1/invites/${invite.code}/accept`).set(bearer(second.accessToken)),
    ]);

    expect(results.filter((result) => result.status === 200)).toHaveLength(1);
    expect((await Invite.findById(invite.id)).uses).toBe(1);
  });

  it('needs a token', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const invite = await createInvite(admin, trip.id);

    const response = await api().post(`/api/v1/invites/${invite.code}/accept`);
    expect(response.status).toBe(401);
  });
});
