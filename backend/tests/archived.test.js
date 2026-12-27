import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import {
  addExpense,
  api,
  bearer,
  createInvite,
  registerUser,
  tripWithMembers,
  uploadAttachment,
} from './helpers/api.js';

/**
 * API_GAPS.md B4 and decision D2: an archived trip is a record, not a
 * workspace. Everything in it can still be read; nothing in it may change.
 */
const archivedTrip = async () => {
  const admin = await registerUser({ name: 'Kshitiz' });
  const friend = await registerUser({ name: 'Sagar' });
  const trip = await tripWithMembers(admin, [friend]);

  const everyone = {
    method: 'equal',
    participants: [{ userId: admin.id }, { userId: friend.id }],
  };
  const expense = await addExpense(admin, trip.id, { amount: 50000, split: everyone });
  const spareAttachment = await uploadAttachment(admin, trip.id);
  const invite = await createInvite(admin, trip.id);

  const settlement = await api()
    .post(`/api/v1/trips/${trip.id}/settlements`)
    .set(bearer(admin.accessToken))
    .send({
      clientId: randomUUID(),
      from: friend.id,
      to: admin.id,
      amount: 25000,
      paymentMethod: 'upi',
    });
  expect(settlement.status).toBe(201);

  const archive = await api().delete(`/api/v1/trips/${trip.id}`).set(bearer(admin.accessToken));
  expect(archive.status).toBe(204);

  return {
    admin,
    friend,
    trip,
    expense,
    spareAttachment,
    invite,
    settlementId: settlement.body.data.id,
  };
};

describe('an archived trip can still be read', () => {
  it('serves every view it served before', async () => {
    const { admin, trip, expense } = await archivedTrip();

    const reads = [
      `/api/v1/trips/${trip.id}`,
      `/api/v1/trips/${trip.id}/members`,
      `/api/v1/trips/${trip.id}/expenses`,
      `/api/v1/trips/${trip.id}/balances`,
      `/api/v1/trips/${trip.id}/settlements`,
      `/api/v1/trips/${trip.id}/settlements/plan`,
      `/api/v1/trips/${trip.id}/reports/summary`,
      `/api/v1/trips/${trip.id}/invites`,
      `/api/v1/expenses/${expense.id}`,
      `/api/v1/expenses/${expense.id}/history`,
    ];

    for (const url of reads) {
      const response = await api().get(url).set(bearer(admin.accessToken));
      expect({ url, status: response.status }).toEqual({ url, status: 200 });
    }
  });

  it('still reports its totals and status', async () => {
    const { admin, trip } = await archivedTrip();

    const response = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(admin.accessToken));

    expect(response.body.data).toMatchObject({
      status: 'archived',
      expenseCount: 1,
      totalSpent: 50000,
    });
  });

  it('still lets a photo be viewed', async () => {
    const { admin, expense } = await archivedTrip();

    const signed = await api()
      .get(`/api/v1/attachments/${expense.attachments[0].id}/url`)
      .set(bearer(admin.accessToken));

    expect(signed.status).toBe(200);
    const path = signed.body.data.url.replace(/^https?:\/\/[^/]+/, '');
    expect((await api().get(path)).status).toBe(200);
  });
});

describe('an archived trip refuses every change with 409', () => {
  it('refuses writes on each route', async () => {
    const { admin, friend, trip, expense, spareAttachment, invite, settlementId } =
      await archivedTrip();
    const token = bearer(admin.accessToken);

    const writes = [
      ['patch', `/api/v1/trips/${trip.id}`, { name: 'Renamed' }],
      ['delete', `/api/v1/trips/${trip.id}`, undefined],
      ['post', `/api/v1/trips/${trip.id}/members`, { userId: friend.id }],
      ['patch', `/api/v1/trips/${trip.id}/members/${friend.id}`, { role: 'admin' }],
      ['delete', `/api/v1/trips/${trip.id}/members/${friend.id}`, undefined],
      ['post', `/api/v1/trips/${trip.id}/invites`, {}],
      ['delete', `/api/v1/trips/${trip.id}/invites/${invite.id}`, undefined],
      ['patch', `/api/v1/expenses/${expense.id}`, { version: 1, description: 'Changed' }],
      ['delete', `/api/v1/expenses/${expense.id}`, { reason: 'Nope' }],
      ['post', `/api/v1/expenses/${expense.id}/comments`, { text: 'Late thought' }],
      ['post', `/api/v1/expenses/${expense.id}/dispute`, { reason: 'duplicate' }],
      ['delete', `/api/v1/attachments/${spareAttachment.id}`, undefined],
      ['delete', `/api/v1/settlements/${settlementId}`, { reason: 'Changed my mind' }],
    ];

    for (const [method, url, body] of writes) {
      const response = await api()[method](url).set(token).send(body);

      expect({ method, url, status: response.status }).toEqual({ method, url, status: 409 });
      expect(response.body.error.code).toBe('CONFLICT');
    }
  });

  it('refuses a new expense and a new photo', async () => {
    const { admin, trip, spareAttachment } = await archivedTrip();

    // A complete, valid body, so the 409 is the archived rule and not validation.
    const expense = await api()
      .post(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(admin.accessToken))
      .send({
        clientId: randomUUID(),
        description: 'Too late',
        amount: 1000,
        category: 'food',
        paymentMethod: 'upi',
        paidBy: admin.id,
        attachmentIds: [spareAttachment.id],
        location: { source: 'none' },
        split: { method: 'equal', participants: [{ userId: admin.id }] },
      });
    expect(expense.status).toBe(409);
    expect(expense.body.error.code).toBe('CONFLICT');

    const photo = await api()
      .post(`/api/v1/trips/${trip.id}/attachments`)
      .set(bearer(admin.accessToken))
      .field('source', 'camera')
      .attach('file', Buffer.from('x'), { filename: 'p.jpg', contentType: 'image/jpeg' });
    expect(photo.status).toBe(409);
  });

  it('refuses a new repayment', async () => {
    const { admin, friend, trip } = await archivedTrip();

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(admin.accessToken))
      .send({
        clientId: randomUUID(),
        from: friend.id,
        to: admin.id,
        amount: 1000,
        paymentMethod: 'upi',
      });

    expect(response.status).toBe(409);
  });

  it('refuses the payer confirming', async () => {
    const admin = await registerUser();
    const payer = await registerUser();
    const trip = await tripWithMembers(admin, [payer], { requirePayerConfirmation: true });
    const expense = await addExpense(admin, trip.id, {
      paidBy: payer.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: payer.id }] },
    });
    await api().delete(`/api/v1/trips/${trip.id}`).set(bearer(admin.accessToken));

    const response = await api()
      .post(`/api/v1/expenses/${expense.id}/confirm`)
      .set(bearer(payer.accessToken));

    expect(response.status).toBe(409);
  });
});

describe('archiving never leaks a trip', () => {
  it('still answers 404, not 409, to somebody who is not a member', async () => {
    const { trip, expense, settlementId, spareAttachment } = await archivedTrip();
    const stranger = await registerUser();
    const token = bearer(stranger.accessToken);

    // A 409 here would tell an outsider the trip exists.
    const probes = [
      ['get', `/api/v1/trips/${trip.id}`, undefined],
      ['patch', `/api/v1/trips/${trip.id}`, { name: 'Renamed' }],
      ['delete', `/api/v1/trips/${trip.id}`, undefined],
      ['post', `/api/v1/trips/${trip.id}/invites`, {}],
      ['patch', `/api/v1/expenses/${expense.id}`, { version: 1, description: 'Changed' }],
      ['post', `/api/v1/expenses/${expense.id}/comments`, { text: 'Nosy' }],
      ['delete', `/api/v1/attachments/${spareAttachment.id}`, undefined],
      ['delete', `/api/v1/settlements/${settlementId}`, { reason: 'Nosy' }],
    ];

    for (const [method, url, body] of probes) {
      const response = await api()[method](url).set(token).send(body);

      expect({ method, url, status: response.status }).toEqual({ method, url, status: 404 });
    }
  });
});
