import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { api, addExpense, bearer, registerUser, tripWithMembers } from './helpers/api.js';

/**
 * The reference trip from BACKEND_AGENT_PROMPT.md §8, built through real HTTP
 * calls so endpoints 40 to 45 are checked against the documented numbers.
 */
const manaliTrip = async () => {
  const kshitiz = await registerUser({ name: 'Kshitiz' });
  const sagar = await registerUser({ name: 'Sagar' });
  const rahul = await registerUser({ name: 'Rahul' });
  const aman = await registerUser({ name: 'Aman' });
  const mohit = await registerUser({ name: 'Mohit' });
  const people = { kshitiz, sagar, rahul, aman, mohit };

  const trip = await tripWithMembers(kshitiz, [sagar, rahul, aman, mohit]);
  const everyone = Object.values(people).map((person) => ({ userId: person.id }));

  const expenses = [
    ['Hotel booking', 500000, 'stay', 'card', kshitiz, rahul, '2026-12-26T04:00:00.000Z'],
    ['Breakfast', 60000, 'food', 'upi', sagar, sagar, '2026-12-26T05:45:00.000Z'],
    ['Petrol', 120000, 'travel', 'card', rahul, rahul, '2026-12-26T08:00:00.000Z'],
    ['Paragliding', 250000, 'activities', 'cash', aman, aman, '2026-12-26T10:30:00.000Z'],
    ['Dinner', 50000, 'food', 'upi', sagar, sagar, '2026-12-26T15:12:00.000Z'],
  ];

  for (const [
    description,
    amount,
    category,
    paymentMethod,
    payer,
    recorder,
    recordedAt,
  ] of expenses) {
    await addExpense(recorder, trip.id, {
      description,
      amount,
      category,
      paymentMethod,
      paidBy: payer.id,
      recordedAt,
      split: { method: 'equal', participants: everyone },
    });
  }

  return { trip, ...people };
};

const balancesOf = (account, tripId) =>
  api().get(`/api/v1/trips/${tripId}/balances`).set(bearer(account.accessToken));

const planOf = (account, tripId) =>
  api().get(`/api/v1/trips/${tripId}/settlements/plan`).set(bearer(account.accessToken));

describe('GET /trips/:tripId/balances (endpoint 40)', () => {
  it('returns exactly the documented numbers', async () => {
    const { trip, kshitiz, sagar, rahul, aman, mohit } = await manaliTrip();

    const response = await balancesOf(kshitiz, trip.id);

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual({
      currency: 'INR',
      totalSpent: 980000,
      disputedCount: 0,
      members: [
        { userId: kshitiz.id, name: 'Kshitiz', paid: 500000, share: 196000, net: 304000 },
        { userId: sagar.id, name: 'Sagar', paid: 110000, share: 196000, net: -86000 },
        { userId: rahul.id, name: 'Rahul', paid: 120000, share: 196000, net: -76000 },
        { userId: aman.id, name: 'Aman', paid: 250000, share: 196000, net: 54000 },
        { userId: mohit.id, name: 'Mohit', paid: 0, share: 196000, net: -196000 },
      ],
    });
  });

  it('always adds up to zero', async () => {
    const { trip, kshitiz } = await manaliTrip();

    const response = await balancesOf(kshitiz, trip.id);
    const total = response.body.data.members.reduce((sum, member) => sum + member.net, 0);

    expect(total).toBe(0);
  });

  it('leaves a deleted expense out', async () => {
    const account = await registerUser();
    const trip = await tripWithMembers(account, []);
    const created = await addExpense(account, trip.id, { amount: 50000 });

    await api()
      .delete(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ reason: 'Entered twice' });

    const response = await balancesOf(account, trip.id);
    expect(response.body.data.totalSpent).toBe(0);
    expect(response.body.data.members[0]).toMatchObject({ paid: 0, share: 0, net: 0 });
  });

  it('keeps a member who left, with their figures', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const friend = await registerUser({ name: 'Sagar' });
    const trip = await tripWithMembers(admin, [friend]);

    await addExpense(admin, trip.id, {
      amount: 50000,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: friend.id }] },
    });
    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${friend.id}`)
      .set(bearer(friend.accessToken));

    const response = await balancesOf(admin, trip.id);

    expect(response.body.data.members).toHaveLength(2);
    expect(response.body.data.members[1]).toMatchObject({
      name: 'Sagar',
      share: 25000,
      net: -25000,
    });
  });

  it('answers 404 for a non-member', async () => {
    const { trip } = await manaliTrip();
    const stranger = await registerUser();

    expect((await balancesOf(stranger, trip.id)).status).toBe(404);
  });

  it('needs a token', async () => {
    const { trip } = await manaliTrip();
    expect((await api().get(`/api/v1/trips/${trip.id}/balances`)).status).toBe(401);
  });
});

describe('GET /trips/:tripId/settlements/plan (endpoint 41)', () => {
  it('returns exactly the four documented transfers, in order', async () => {
    const { trip, kshitiz, sagar, rahul, aman, mohit } = await manaliTrip();

    const response = await planOf(kshitiz, trip.id);

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual([
      {
        from: { id: mohit.id, name: 'Mohit' },
        to: { id: kshitiz.id, name: 'Kshitiz' },
        amount: 196000,
      },
      {
        from: { id: sagar.id, name: 'Sagar' },
        to: { id: kshitiz.id, name: 'Kshitiz' },
        amount: 86000,
      },
      {
        from: { id: rahul.id, name: 'Rahul' },
        to: { id: kshitiz.id, name: 'Kshitiz' },
        amount: 22000,
      },
      { from: { id: rahul.id, name: 'Rahul' }, to: { id: aman.id, name: 'Aman' }, amount: 54000 },
    ]);
  });

  it('empties once every suggested repayment is recorded', async () => {
    const { trip, kshitiz } = await manaliTrip();
    const plan = (await planOf(kshitiz, trip.id)).body.data;

    for (const transfer of plan) {
      const response = await api()
        .post(`/api/v1/trips/${trip.id}/settlements`)
        .set(bearer(kshitiz.accessToken))
        .send({
          clientId: randomUUID(),
          from: transfer.from.id,
          to: transfer.to.id,
          amount: transfer.amount,
          paymentMethod: 'upi',
        });
      expect(response.status).toBe(201);
    }

    const after = await balancesOf(kshitiz, trip.id);
    expect(after.body.data.members.every((member) => member.net === 0)).toBe(true);
    expect((await planOf(kshitiz, trip.id)).body.data).toEqual([]);
  });
});

describe('POST /trips/:tripId/settlements (endpoint 42)', () => {
  const recordBody = (from, to, overrides = {}) => ({
    clientId: randomUUID(),
    from: from.id,
    to: to.id,
    amount: 10000,
    paymentMethod: 'upi',
    ...overrides,
  });

  it('records a repayment and moves the balances', async () => {
    const { trip, kshitiz, mohit } = await manaliTrip();

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(mohit.accessToken))
      .send(recordBody(mohit, kshitiz, { amount: 196000, reference: 'UPI 9920' }));

    expect(response.status).toBe(201);
    expect(response.body.data).toMatchObject({
      from: { id: mohit.id, name: 'Mohit' },
      to: { id: kshitiz.id, name: 'Kshitiz' },
      amount: 196000,
      paymentMethod: 'upi',
      reference: 'UPI 9920',
      status: 'recorded',
    });

    const balances = await balancesOf(kshitiz, trip.id);
    expect(balances.body.data.members.find((m) => m.name === 'Mohit').net).toBe(0);
    expect(balances.body.data.members.find((m) => m.name === 'Kshitiz').net).toBe(108000);
  });

  it('returns the same repayment with 200 when the clientId repeats', async () => {
    const { trip, kshitiz, mohit } = await manaliTrip();
    const body = recordBody(mohit, kshitiz);

    const first = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(mohit.accessToken))
      .send(body);
    const second = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(mohit.accessToken))
      .send(body);

    expect(first.status).toBe(201);
    expect(second.status).toBe(200);
    expect(second.body.data.id).toBe(first.body.data.id);
  });

  it('refuses a repayment to yourself', async () => {
    const { trip, mohit } = await manaliTrip();

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(mohit.accessToken))
      .send(recordBody(mohit, mohit));

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('to');
  });

  it('refuses somebody outside the trip', async () => {
    const { trip, kshitiz } = await manaliTrip();
    const stranger = await registerUser();

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(kshitiz.accessToken))
      .send(recordBody(stranger, kshitiz));

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('from');
  });

  it('stops a member recording a repayment between two other people', async () => {
    const { trip, sagar, rahul, mohit } = await manaliTrip();

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(mohit.accessToken))
      .send(recordBody(sagar, rahul));

    expect(response.status).toBe(403);
  });

  // API_GAPS.md B3: the plan names people who left, so recording must accept them.
  it('settles a debt owed by somebody who has left the trip', async () => {
    const { trip, kshitiz, mohit } = await manaliTrip();
    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${mohit.id}`)
      .set(bearer(mohit.accessToken));

    const plan = await planOf(kshitiz, trip.id);
    expect(plan.body.data[0].from.id).toBe(mohit.id);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(kshitiz.accessToken))
      .send(recordBody(mohit, kshitiz, { amount: 196000 }));

    expect(response.status).toBe(201);

    const balances = await balancesOf(kshitiz, trip.id);
    expect(balances.body.data.members.find((member) => member.name === 'Mohit').net).toBe(0);
  });

  it('still refuses somebody who was never in the trip', async () => {
    const { trip, kshitiz } = await manaliTrip();
    const stranger = await registerUser();

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(kshitiz.accessToken))
      .send(recordBody(stranger, kshitiz));

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('from');
  });

  it('lets an admin record a repayment between two other people', async () => {
    const { trip, kshitiz, sagar, rahul } = await manaliTrip();

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(kshitiz.accessToken))
      .send(recordBody(sagar, rahul));

    expect(response.status).toBe(201);
  });
});

describe('GET /trips/:tripId/settlements (endpoint 43)', () => {
  it('lists what has been recorded, newest first', async () => {
    const { trip, kshitiz, mohit, sagar } = await manaliTrip();

    for (const from of [mohit, sagar]) {
      await api()
        .post(`/api/v1/trips/${trip.id}/settlements`)
        .set(bearer(kshitiz.accessToken))
        .send({
          clientId: randomUUID(),
          from: from.id,
          to: kshitiz.id,
          amount: 10000,
          paymentMethod: 'cash',
        });
    }

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(kshitiz.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data).toHaveLength(2);
    expect(response.body.data.map((entry) => entry.from.name)).toEqual(['Sagar', 'Mohit']);
  });
});

describe('DELETE /settlements/:settlementId (endpoint 44)', () => {
  const record = async (actor, trip, from, to, amount) => {
    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(actor.accessToken))
      .send({ clientId: randomUUID(), from: from.id, to: to.id, amount, paymentMethod: 'upi' });
    expect(response.status).toBe(201);
    return response.body.data;
  };

  it('cancels the repayment and puts the balances back', async () => {
    const { trip, kshitiz, mohit } = await manaliTrip();
    const before = await balancesOf(kshitiz, trip.id);
    const settlement = await record(mohit, trip, mohit, kshitiz, 196000);

    const response = await api()
      .delete(`/api/v1/settlements/${settlement.id}`)
      .set(bearer(mohit.accessToken))
      .send({ reason: 'Recorded by mistake' });

    expect(response.status).toBe(204);

    const after = await balancesOf(kshitiz, trip.id);
    expect(after.body.data).toEqual(before.body.data);

    const list = await api()
      .get(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(kshitiz.accessToken));
    expect(list.body.data[0].status).toBe('cancelled');
  });

  it('needs a reason', async () => {
    const { trip, kshitiz, mohit } = await manaliTrip();
    const settlement = await record(mohit, trip, mohit, kshitiz, 10000);

    const response = await api()
      .delete(`/api/v1/settlements/${settlement.id}`)
      .set(bearer(mohit.accessToken))
      .send({});

    expect(response.status).toBe(400);
  });

  it('lets an admin cancel somebody else’s entry, but not a bystander', async () => {
    const { trip, kshitiz, mohit, sagar } = await manaliTrip();
    const settlement = await record(mohit, trip, mohit, kshitiz, 10000);

    const bystander = await api()
      .delete(`/api/v1/settlements/${settlement.id}`)
      .set(bearer(sagar.accessToken))
      .send({ reason: 'Not mine' });
    expect(bystander.status).toBe(403);

    const admin = await api()
      .delete(`/api/v1/settlements/${settlement.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ reason: 'Cleaning up' });
    expect(admin.status).toBe(204);
  });

  it('answers 404 for somebody outside the trip', async () => {
    const { trip, kshitiz, mohit } = await manaliTrip();
    const settlement = await record(mohit, trip, mohit, kshitiz, 10000);
    const stranger = await registerUser();

    const response = await api()
      .delete(`/api/v1/settlements/${settlement.id}`)
      .set(bearer(stranger.accessToken))
      .send({ reason: 'Nosy' });

    expect(response.status).toBe(404);
  });
});

describe('GET /trips/:tripId/reports/summary (endpoint 45)', () => {
  it('totals by category and by person', async () => {
    const { trip, kshitiz, sagar, rahul, aman, mohit } = await manaliTrip();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/reports/summary`)
      .set(bearer(kshitiz.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.totalSpent).toBe(980000);
    expect(response.body.data.byCategory).toEqual([
      { category: 'food', amount: 110000, count: 2 },
      { category: 'stay', amount: 500000, count: 1 },
      { category: 'travel', amount: 120000, count: 1 },
      { category: 'activities', amount: 250000, count: 1 },
    ]);
    expect(response.body.data.byPerson).toEqual([
      { userId: kshitiz.id, name: 'Kshitiz', paid: 500000, share: 196000 },
      { userId: sagar.id, name: 'Sagar', paid: 110000, share: 196000 },
      { userId: rahul.id, name: 'Rahul', paid: 120000, share: 196000 },
      { userId: aman.id, name: 'Aman', paid: 250000, share: 196000 },
      { userId: mohit.id, name: 'Mohit', paid: 0, share: 196000 },
    ]);
  });

  it('answers 404 for a non-member', async () => {
    const { trip } = await manaliTrip();
    const stranger = await registerUser();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/reports/summary`)
      .set(bearer(stranger.accessToken));

    expect(response.status).toBe(404);
  });
});
