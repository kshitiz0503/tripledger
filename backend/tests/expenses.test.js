import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { Attachment } from '../src/modules/attachments/attachment.model.js';
import { Expense } from '../src/modules/expenses/expense.model.js';
import { ExpenseHistory } from '../src/modules/history/history.model.js';
import {
  addExpense,
  api,
  bearer,
  createTrip,
  expenseInput,
  registerUser,
  tripWithMembers,
  uploadAttachment,
} from './helpers/api.js';

const post = (account, tripId, body) =>
  api().post(`/api/v1/trips/${tripId}/expenses`).set(bearer(account.accessToken)).send(body);

const historyFor = (expenseId) => ExpenseHistory.find({ expenseId }).sort({ createdAt: 1 });

describe('POST /trips/:tripId/expenses (endpoint 30)', () => {
  it('records an expense with its split, proof and location', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const friend = await registerUser({ name: 'Sagar' });
    const trip = await tripWithMembers(admin, [friend]);

    const body = await expenseInput(admin, trip.id, {
      amount: 50000,
      paidBy: friend.id,
      split: {
        method: 'equal',
        participants: [{ userId: admin.id }, { userId: friend.id }],
      },
    });

    const response = await post(admin, trip.id, body);

    expect(response.status).toBe(201);
    expect(response.body.data).toMatchObject({
      tripId: trip.id,
      description: 'Dinner',
      amount: 50000,
      currency: 'INR',
      category: 'food',
      paymentMethod: 'upi',
      paidBy: { id: friend.id, name: 'Sagar' },
      addedBy: { id: admin.id, name: 'Kshitiz' },
      isEdited: false,
      version: 1,
      deletedAt: null,
    });
    expect(response.body.data.split.participants).toEqual([
      { userId: admin.id, name: 'Kshitiz', share: 25000 },
      { userId: friend.id, name: 'Sagar', share: 25000 },
    ]);
    expect(response.body.data.attachments).toEqual([
      { id: body.attachmentIds[0], source: 'camera' },
    ]);
    expect(response.body.data.location).toEqual({
      source: 'gps',
      latitude: 32.253,
      longitude: 77.178,
      accuracyM: 12,
      address: 'Old Manali',
    });
  });

  it('refuses an expense with no proof', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const body = await expenseInput(account, trip.id, { attachmentIds: [] });

    const response = await post(account, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(response.body.error.fields.attachmentIds).toBe('Attach at least one photo as proof.');
    expect(await Expense.countDocuments({})).toBe(0);
  });

  it('refuses an expense when the attachment field is missing altogether', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const { attachmentIds: _ignored, ...body } = await expenseInput(account, trip.id);

    const response = await post(account, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.fields.attachmentIds).toBe('Required');
  });

  it('refuses a photo somebody else uploaded', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const theirs = await uploadAttachment(friend, trip.id);

    const body = await expenseInput(admin, trip.id, { attachmentIds: [theirs.id] });
    const response = await post(admin, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('attachmentIds');
  });

  it('refuses a photo that is already in use', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const first = await addExpense(account, trip.id);

    const body = await expenseInput(account, trip.id, {
      attachmentIds: [first.attachments[0].id],
    });
    const response = await post(account, trip.id, body);

    expect(response.status).toBe(400);
  });

  it('refuses a payer who is not in the trip', async () => {
    const account = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(account);

    const body = await expenseInput(account, trip.id, { paidBy: stranger.id });
    const response = await post(account, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('paidBy');
  });

  it('refuses a participant who is not in the trip', async () => {
    const account = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(account);

    const body = await expenseInput(account, trip.id, {
      split: { method: 'equal', participants: [{ userId: account.id }, { userId: stranger.id }] },
    });
    const response = await post(account, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('split.participants');
  });

  it('refuses a currency the trip does not use', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const body = await expenseInput(account, trip.id, { currency: 'USD' });
    const response = await post(account, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('currency');
  });

  it('refuses shares that do not add up', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const body = await expenseInput(account, trip.id, {
      amount: 50000,
      split: { method: 'amount', participants: [{ userId: account.id, amount: 40000 }] },
    });
    const response = await post(account, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('SPLIT_MISMATCH');
  });

  it('refuses an addedBy sent in the body', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const body = { ...(await expenseInput(admin, trip.id)), addedBy: friend.id };
    const response = await post(admin, trip.id, body);

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toEqual({ addedBy: 'Unexpected field.' });
  });

  it('takes addedBy from the token', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);

    const body = await expenseInput(friend, trip.id, {
      paidBy: admin.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: friend.id }] },
    });
    const created = await post(friend, trip.id, body);

    expect(created.body.data.addedBy.id).toBe(friend.id);
  });

  it('answers 404 for a trip the user is not in', async () => {
    const owner = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(owner);
    const body = await expenseInput(owner, trip.id);

    const response = await post(stranger, trip.id, body);
    expect(response.status).toBe(404);
  });

  it('needs a token', async () => {
    const owner = await registerUser();
    const trip = await createTrip(owner);
    const body = await expenseInput(owner, trip.id);

    const response = await api().post(`/api/v1/trips/${trip.id}/expenses`).send(body);
    expect(response.status).toBe(401);
  });
});

describe('the first status (API.md §3.5 rule 6)', () => {
  it('is confirmed when the payer records their own payment', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const created = await addExpense(account, trip.id, { paidBy: account.id });
    expect(created.status).toBe('confirmed');
  });

  it('is recorded when somebody else pays and the trip asks for no confirmation', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend], { requirePayerConfirmation: false });

    const created = await addExpense(admin, trip.id, {
      paidBy: friend.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: friend.id }] },
    });

    expect(created.status).toBe('recorded');
  });

  it('is pending when the trip does ask the payer to confirm', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend], { requirePayerConfirmation: true });

    const created = await addExpense(admin, trip.id, {
      paidBy: friend.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: friend.id }] },
    });

    expect(created.status).toBe('pending');
  });
});

describe('clientId makes a retry safe (API.md §3.5 rule 7)', () => {
  it('returns the same expense with 200 when sent twice', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const body = await expenseInput(account, trip.id);

    const first = await post(account, trip.id, body);
    const second = await post(account, trip.id, body);

    expect(first.status).toBe(201);
    expect(second.status).toBe(200);
    expect(second.body.data.id).toBe(first.body.data.id);
    expect(await Expense.countDocuments({})).toBe(1);
  });

  it('creates exactly one expense from two requests in flight at once', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const body = await expenseInput(account, trip.id);

    const [first, second] = await Promise.all([
      post(account, trip.id, body),
      post(account, trip.id, body),
    ]);

    expect([first.status, second.status].sort()).toEqual([200, 201]);
    expect(first.body.data.id).toBe(second.body.data.id);
    expect(await Expense.countDocuments({})).toBe(1);
    expect(await ExpenseHistory.countDocuments({})).toBe(1);
  });

  it('scopes the clientId to the user, so two people can use the same one', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const clientId = randomUUID();

    const mine = await post(
      admin,
      trip.id,
      await expenseInput(admin, trip.id, {
        clientId,
        split: { method: 'equal', participants: [{ userId: admin.id }] },
      }),
    );
    const theirs = await post(
      friend,
      trip.id,
      await expenseInput(friend, trip.id, {
        clientId,
        split: { method: 'equal', participants: [{ userId: friend.id }] },
      }),
    );

    expect(mine.status).toBe(201);
    expect(theirs.status).toBe(201);
    expect(await Expense.countDocuments({})).toBe(2);
  });
});

describe('GET /trips/:tripId/expenses (endpoint 31)', () => {
  const seedTimeline = async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    await addExpense(account, trip.id, {
      description: 'Hotel booking',
      amount: 500000,
      category: 'stay',
      paymentMethod: 'card',
      recordedAt: '2026-12-26T04:00:00.000Z',
      location: { source: 'manual', address: 'Mall Road, Manali' },
    });
    await addExpense(account, trip.id, {
      description: 'Breakfast',
      amount: 60000,
      category: 'food',
      recordedAt: '2026-12-27T05:45:00.000Z',
    });

    return { account, trip };
  };

  it('returns the newest first, with paging meta', async () => {
    const { account, trip } = await seedTimeline();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(account.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.map((expense) => expense.description)).toEqual([
      'Breakfast',
      'Hotel booking',
    ]);
    expect(response.body.meta).toEqual({ page: 1, limit: 20, total: 2 });
  });

  it.each([
    ['category=stay', ['Hotel booking']],
    ['paymentMethod=card', ['Hotel booking']],
    ['search=breakfast', ['Breakfast']],
    ['search=mall road', ['Hotel booking']],
    ['from=2026-12-27', ['Breakfast']],
    ['to=2026-12-26', ['Hotel booking']],
    ['edited=true', []],
  ])('filters with ?%s', async (query, expected) => {
    const { account, trip } = await seedTimeline();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/expenses?${query}`)
      .set(bearer(account.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.map((expense) => expense.description)).toEqual(expected);
  });

  it('treats search text as literal, never as a pattern', async () => {
    const { account, trip } = await seedTimeline();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/expenses?search=${encodeURIComponent('.*')}`)
      .set(bearer(account.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data).toEqual([]);
  });

  it('pages with limit and page', async () => {
    const { account, trip } = await seedTimeline();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/expenses?page=2&limit=1`)
      .set(bearer(account.accessToken));

    expect(response.body.data.map((expense) => expense.description)).toEqual(['Hotel booking']);
    expect(response.body.meta).toEqual({ page: 2, limit: 1, total: 2 });
  });

  it('refuses a limit above the maximum', async () => {
    const { account, trip } = await seedTimeline();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/expenses?limit=500`)
      .set(bearer(account.accessToken));

    expect(response.status).toBe(400);
  });

  it('refuses an unknown filter', async () => {
    const { account, trip } = await seedTimeline();

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/expenses?somethingElse=1`)
      .set(bearer(account.accessToken));

    expect(response.status).toBe(400);
  });

  // API_GAPS.md B5: `from` and `to` meant UTC days, so a late-evening expense in
  // India was filed under the day before.
  describe('date filters follow the time zone that is asked for', () => {
    const lateNightTrip = async () => {
      const account = await registerUser();
      const trip = await createTrip(account);
      // 02:00 on 27 December in India.
      await addExpense(account, trip.id, {
        description: 'Late dinner',
        recordedAt: '2026-12-26T20:30:00.000Z',
      });
      return { account, trip };
    };

    const found = async (account, tripId, query) => {
      const response = await api()
        .get(`/api/v1/trips/${tripId}/expenses?${query}`)
        .set(bearer(account.accessToken));
      expect(response.status).toBe(200);
      return response.body.data.map((expense) => expense.description);
    };

    it('files it under 26 December with no zone, as UTC days do', async () => {
      const { account, trip } = await lateNightTrip();

      expect(await found(account, trip.id, 'from=2026-12-26&to=2026-12-26')).toEqual([
        'Late dinner',
      ]);
      expect(await found(account, trip.id, 'from=2026-12-27&to=2026-12-27')).toEqual([]);
    });

    it('files it under 27 December for Asia/Kolkata', async () => {
      const { account, trip } = await lateNightTrip();

      expect(
        await found(account, trip.id, 'from=2026-12-27&to=2026-12-27&tz=Asia/Kolkata'),
      ).toEqual(['Late dinner']);
      expect(
        await found(account, trip.id, 'from=2026-12-26&to=2026-12-26&tz=Asia/Kolkata'),
      ).toEqual([]);
    });

    it('applies the zone to an open-ended range too', async () => {
      const { account, trip } = await lateNightTrip();

      expect(await found(account, trip.id, 'from=2026-12-27&tz=Asia/Kolkata')).toEqual([
        'Late dinner',
      ]);
      expect(await found(account, trip.id, 'to=2026-12-26&tz=Asia/Kolkata')).toEqual([]);
    });

    it('refuses a zone that does not exist', async () => {
      const { account, trip } = await lateNightTrip();

      const response = await api()
        .get(`/api/v1/trips/${trip.id}/expenses?from=2026-12-27&tz=Mars/Olympus`)
        .set(bearer(account.accessToken));

      expect(response.status).toBe(400);
      expect(response.body.error.fields).toHaveProperty('tz');
    });

    it('ignores a zone when no dates are given', async () => {
      const { account, trip } = await lateNightTrip();

      expect(await found(account, trip.id, 'tz=Asia/Kolkata')).toEqual(['Late dinner']);
    });
  });
});

describe('GET /expenses/:expenseId (endpoint 32)', () => {
  it('returns the full record to a trip member', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const created = await addExpense(admin, trip.id);

    const response = await api()
      .get(`/api/v1/expenses/${created.id}`)
      .set(bearer(friend.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.id).toBe(created.id);
  });

  it('answers 404 for somebody outside the trip', async () => {
    const owner = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(owner);
    const created = await addExpense(owner, trip.id);

    const response = await api()
      .get(`/api/v1/expenses/${created.id}`)
      .set(bearer(stranger.accessToken));

    expect(response.status).toBe(404);
    expect(response.body.error.code).toBe('NOT_FOUND');
  });
});

describe('PATCH /expenses/:expenseId (endpoint 33)', () => {
  it('edits the amount and re-divides an equal split', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const created = await addExpense(admin, trip.id, {
      amount: 50000,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: friend.id }] },
    });

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 1, amount: 55000, reason: 'Forgot to include the dessert' });

    expect(response.status).toBe(200);
    expect(response.body.data.amount).toBe(55000);
    expect(response.body.data.version).toBe(2);
    expect(response.body.data.isEdited).toBe(true);
    expect(response.body.data.split.participants.map((entry) => entry.share)).toEqual([
      27500, 27500,
    ]);
  });

  it('answers 409 for an out-of-date version', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, description: 'First edit' });

    const stale = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, description: 'Second edit' });

    expect(stale.status).toBe(409);
    expect(stale.body.error.code).toBe('CONFLICT');
  });

  it('lets only one of two simultaneous edits through', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    const results = await Promise.all([
      api()
        .patch(`/api/v1/expenses/${created.id}`)
        .set(bearer(account.accessToken))
        .send({ version: 1, description: 'One' }),
      api()
        .patch(`/api/v1/expenses/${created.id}`)
        .set(bearer(account.accessToken))
        .send({ version: 1, description: 'Two' }),
    ]);

    expect(results.filter((result) => result.status === 200)).toHaveLength(1);
    expect(results.filter((result) => result.status === 409)).toHaveLength(1);
  });

  it.each([
    ['amount', { amount: 60000 }],
    ['payer', { paidBy: null }],
  ])('needs a reason when the %s changes', async (_label, change) => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const created = await addExpense(admin, trip.id, {
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: friend.id }] },
    });

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 1, ...change, paidBy: change.paidBy === null ? friend.id : undefined });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('REASON_REQUIRED');
  });

  it('needs no reason for a description change', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, description: 'Dinner at the cafe' });

    expect(response.status).toBe(200);
  });

  it('works out the status again against the person editing', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend], { requirePayerConfirmation: true });
    const created = await addExpense(admin, trip.id, {
      paidBy: friend.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: friend.id }] },
    });
    expect(created.status).toBe('pending');

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 1, paidBy: admin.id, reason: 'I paid after all' });

    expect(response.status).toBe(200);
    expect(response.body.data.status).toBe('confirmed');
  });

  it('refuses an empty photo list', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, attachmentIds: [] });

    expect(response.status).toBe(400);
  });

  it('swaps the photos and leaves the replaced one in the record', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);
    const replacement = await uploadAttachment(account, trip.id, 'gallery');

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, attachmentIds: [replacement.id] });

    expect(response.status).toBe(200);
    expect(response.body.data.attachments).toEqual([{ id: replacement.id, source: 'gallery' }]);

    const replaced = await Attachment.findById(created.attachments[0].id);
    expect(String(replaced.expenseId)).toBe(created.id);
  });

  // API_GAPS.md B1: the editor need not be the uploader of photos already there.
  it('lets the payer add a photo while keeping the one the recorder uploaded', async () => {
    const admin = await registerUser();
    const payer = await registerUser();
    const trip = await tripWithMembers(admin, [payer]);
    const created = await addExpense(admin, trip.id, {
      paidBy: payer.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: payer.id }] },
    });
    const recorderPhoto = created.attachments[0].id;
    const payerPhoto = await uploadAttachment(payer, trip.id, 'gallery');

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(payer.accessToken))
      .send({ version: 1, attachmentIds: [recorderPhoto, payerPhoto.id] });

    expect(response.status).toBe(200);
    expect(response.body.data.attachments.map((photo) => photo.id)).toEqual([
      recorderPhoto,
      payerPhoto.id,
    ]);
  });

  it('lets an admin drop a photo from an expense somebody else recorded', async () => {
    const admin = await registerUser();
    const recorder = await registerUser();
    const trip = await tripWithMembers(admin, [recorder]);
    const created = await addExpense(recorder, trip.id, {
      paidBy: recorder.id,
      split: { method: 'equal', participants: [{ userId: recorder.id }] },
    });
    const extra = await uploadAttachment(recorder, trip.id);
    await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(recorder.accessToken))
      .send({ version: 1, attachmentIds: [created.attachments[0].id, extra.id] });

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 2, attachmentIds: [extra.id] });

    expect(response.status).toBe(200);
    expect(response.body.data.attachments.map((photo) => photo.id)).toEqual([extra.id]);
  });

  it('still refuses a photo belonging to no expense that somebody else uploaded', async () => {
    const admin = await registerUser();
    const payer = await registerUser();
    const trip = await tripWithMembers(admin, [payer]);
    const created = await addExpense(admin, trip.id, {
      paidBy: payer.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: payer.id }] },
    });
    const loose = await uploadAttachment(admin, trip.id);

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(payer.accessToken))
      .send({ version: 1, attachmentIds: [loose.id] });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('attachmentIds');
  });

  // API_GAPS.md B6: an untouched split must not be re-checked.
  it('changes the payer even though somebody in the split has left', async () => {
    const admin = await registerUser();
    const leaver = await registerUser();
    const payer = await registerUser();
    const trip = await tripWithMembers(admin, [leaver, payer]);
    const created = await addExpense(admin, trip.id, {
      split: {
        method: 'equal',
        participants: [{ userId: admin.id }, { userId: leaver.id }, { userId: payer.id }],
      },
    });
    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${leaver.id}`)
      .set(bearer(leaver.accessToken));

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 1, paidBy: payer.id, reason: 'They paid in the end' });

    expect(response.status).toBe(200);
    expect(response.body.data.paidBy.id).toBe(payer.id);
    // The shares are untouched, so the person who left keeps theirs.
    expect(response.body.data.split.participants).toHaveLength(3);
  });

  it('still refuses a new split that names somebody who left', async () => {
    const admin = await registerUser();
    const leaver = await registerUser();
    const trip = await tripWithMembers(admin, [leaver]);
    const created = await addExpense(admin, trip.id, {
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: leaver.id }] },
    });
    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${leaver.id}`)
      .set(bearer(leaver.accessToken));

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(admin.accessToken))
      .send({
        version: 1,
        split: { method: 'equal', participants: [{ userId: admin.id }, { userId: leaver.id }] },
      });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('split.participants');
  });

  it('still refuses a payer who has left', async () => {
    const admin = await registerUser();
    const leaver = await registerUser();
    const trip = await tripWithMembers(admin, [leaver]);
    const created = await addExpense(admin, trip.id, {
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: leaver.id }] },
    });
    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${leaver.id}`)
      .set(bearer(leaver.accessToken));

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 1, paidBy: leaver.id, reason: 'Trying the wrong person' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('paidBy');
  });

  it.each([
    ['addedBy', { addedBy: '665f00000000000000000001' }],
    ['clientId', { clientId: '0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f11' }],
    ['serverCreatedAt', { serverCreatedAt: '2020-01-01T00:00:00.000Z' }],
    ['currency', { currency: 'USD' }],
  ])('never lets %s change', async (_label, change) => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    const response = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, ...change });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty(Object.keys(change)[0]);
  });

  it('lets the payer and an admin edit, but nobody else', async () => {
    const admin = await registerUser();
    const payer = await registerUser();
    const other = await registerUser();
    const trip = await tripWithMembers(admin, [payer, other]);
    const created = await addExpense(admin, trip.id, {
      paidBy: payer.id,
      split: {
        method: 'equal',
        participants: [{ userId: admin.id }, { userId: payer.id }, { userId: other.id }],
      },
    });

    const byPayer = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(payer.accessToken))
      .send({ version: 1, description: 'Payer edit' });
    expect(byPayer.status).toBe(200);

    const byOther = await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(other.accessToken))
      .send({ version: 2, description: 'Not allowed' });
    expect(byOther.status).toBe(403);
  });
});

describe('DELETE /expenses/:expenseId (endpoint 34)', () => {
  it('soft deletes with a reason and keeps the record', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    const response = await api()
      .delete(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ reason: 'Entered twice' });

    expect(response.status).toBe(204);
    expect(await Expense.countDocuments({})).toBe(1);

    const timeline = await api()
      .get(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(account.accessToken));
    expect(timeline.body.data).toEqual([]);

    const withDeleted = await api()
      .get(`/api/v1/trips/${trip.id}/expenses?deleted=only`)
      .set(bearer(account.accessToken));
    expect(withDeleted.body.data).toHaveLength(1);
    expect(withDeleted.body.data[0].deletedAt).toEqual(expect.any(String));
  });

  it('needs a reason', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    const response = await api()
      .delete(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({});

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('reason');
  });

  it('stops somebody who is neither the recorder, the payer nor an admin', async () => {
    const admin = await registerUser();
    const other = await registerUser();
    const trip = await tripWithMembers(admin, [other]);
    const created = await addExpense(admin, trip.id, {
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: other.id }] },
    });

    const response = await api()
      .delete(`/api/v1/expenses/${created.id}`)
      .set(bearer(other.accessToken))
      .send({ reason: 'Not mine to delete' });

    expect(response.status).toBe(403);
  });
});

describe('expense history is written from day one (PLAN.md Step 5)', () => {
  it('records the create, the edit and the delete', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id);

    await api()
      .patch(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, amount: 55000, reason: 'Forgot the dessert' });

    await api()
      .delete(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ reason: 'Entered twice' });

    const entries = await historyFor(created.id);

    const plainChanges = (entry) =>
      entry.changes.map(({ field, from, to }) => ({ field, from, to }));

    expect(entries.map((entry) => entry.action)).toEqual(['created', 'edited', 'deleted']);
    expect(plainChanges(entries[1])).toContainEqual({ field: 'amount', from: 50000, to: 55000 });
    expect(entries[1].reason).toBe('Forgot the dessert');
    expect(entries[2].reason).toBe('Entered twice');
    expect(entries.every((entry) => String(entry.actorId) === account.id)).toBe(true);
  });

  it('writes no history when the expense was refused', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const body = await expenseInput(account, trip.id, { attachmentIds: [] });

    await post(account, trip.id, body);

    expect(await ExpenseHistory.countDocuments({})).toBe(0);
  });
});

describe('GET /users/me/activity (endpoint 11)', () => {
  it('returns recent expenses across my trips', async () => {
    const account = await registerUser();
    const first = await createTrip(account);
    const second = await createTrip(account, { name: 'Goa Trip' });

    await addExpense(account, first.id, { description: 'Manali dinner' });
    await addExpense(account, second.id, {
      description: 'Goa lunch',
      recordedAt: '2026-12-27T08:00:00.000Z',
    });

    const response = await api().get('/api/v1/users/me/activity').set(bearer(account.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.map((expense) => expense.description)).toEqual([
      'Goa lunch',
      'Manali dinner',
    ]);
    expect(response.body.meta.total).toBe(2);
  });

  it('never includes a trip I am not in', async () => {
    const owner = await registerUser();
    const trip = await createTrip(owner);
    await addExpense(owner, trip.id);
    const stranger = await registerUser();

    const response = await api().get('/api/v1/users/me/activity').set(bearer(stranger.accessToken));

    expect(response.body.data).toEqual([]);
  });

  it('needs a token', async () => {
    expect((await api().get('/api/v1/users/me/activity')).status).toBe(401);
  });
});

describe('trip totals come from real expenses (PLAN.md Step 5)', () => {
  it('fills in totals and the latest three on the dashboard', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    for (const [index, description] of ['One', 'Two', 'Three', 'Four'].entries()) {
      await addExpense(account, trip.id, {
        description,
        amount: 10000 * (index + 1),
        recordedAt: `2026-12-2${6 + index}T05:00:00.000Z`,
      });
    }

    const detail = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(account.accessToken));

    expect(detail.body.data.expenseCount).toBe(4);
    expect(detail.body.data.totalSpent).toBe(100000);
    expect(detail.body.data.latestExpenses.map((expense) => expense.description)).toEqual([
      'Four',
      'Three',
      'Two',
    ]);

    const list = await api().get('/api/v1/trips').set(bearer(account.accessToken));
    expect(list.body.data[0]).toMatchObject({ expenseCount: 4, totalSpent: 100000 });
  });

  it('leaves a deleted expense out of the totals', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const created = await addExpense(account, trip.id, { amount: 50000 });

    await api()
      .delete(`/api/v1/expenses/${created.id}`)
      .set(bearer(account.accessToken))
      .send({ reason: 'Entered twice' });

    const detail = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(account.accessToken));
    expect(detail.body.data).toMatchObject({ expenseCount: 0, totalSpent: 0 });
  });

  it('refuses a currency change once the trip has expenses', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const before = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set(bearer(account.accessToken))
      .send({ currency: 'USD' });
    expect(before.status).toBe(200);

    await addExpense(account, trip.id, { currency: 'USD' });

    const after = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set(bearer(account.accessToken))
      .send({ currency: 'INR' });

    expect(after.status).toBe(400);
    expect(after.body.error.fields).toHaveProperty('currency');
  });
});
