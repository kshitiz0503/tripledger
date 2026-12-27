import { describe, expect, it } from 'vitest';
import { addExpense, api, bearer, registerUser, tripWithMembers } from './helpers/api.js';

const historyOf = (account, expenseId) =>
  api().get(`/api/v1/expenses/${expenseId}/history`).set(bearer(account.accessToken));

const comment = (account, expenseId, body) =>
  api().post(`/api/v1/expenses/${expenseId}/comments`).set(bearer(account.accessToken)).send(body);

describe('GET /expenses/:expenseId/history (endpoint 39)', () => {
  it('returns the create entry in the documented shape', async () => {
    const account = await registerUser({ name: 'Kshitiz' });
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id, { amount: 50000 });

    const response = await historyOf(account, expense.id);

    expect(response.status).toBe(200);
    expect(response.body.data).toHaveLength(1);
    expect(response.body.data[0]).toEqual({
      id: expect.stringMatching(/^[0-9a-f]{24}$/),
      action: 'created',
      actor: { id: account.id, name: 'Kshitiz' },
      changes: [
        { field: 'amount', from: null, to: 50000 },
        { field: 'paidBy', from: null, to: account.id },
      ],
      reason: null,
      comment: null,
      createdAt: expect.any(String),
    });
  });

  it('puts the newest entry first and names every actor', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const payer = await registerUser({ name: 'Sagar' });
    const trip = await tripWithMembers(admin, [payer], { requirePayerConfirmation: true });
    const expense = await addExpense(admin, trip.id, {
      paidBy: payer.id,
      split: { method: 'equal', participants: [{ userId: admin.id }, { userId: payer.id }] },
    });

    await api()
      .post(`/api/v1/expenses/${expense.id}/dispute`)
      .set(bearer(payer.accessToken))
      .send({ reason: 'wrong_amount', comment: 'The bill was 450' });
    await api()
      .patch(`/api/v1/expenses/${expense.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 2, amount: 45000, reason: 'Corrected it' });

    const response = await historyOf(admin, expense.id);

    expect(response.body.data.map((entry) => entry.action)).toEqual([
      'edited',
      'disputed',
      'created',
    ]);
    expect(response.body.data[0]).toMatchObject({
      actor: { id: admin.id, name: 'Kshitiz' },
      reason: 'Corrected it',
      changes: [{ field: 'amount', from: 50000, to: 45000 }],
    });
    expect(response.body.data[1]).toMatchObject({
      actor: { id: payer.id, name: 'Sagar' },
      reason: 'wrong_amount',
      comment: 'The bill was 450',
    });
  });

  it('records a deletion with its reason', async () => {
    const account = await registerUser();
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id);

    await api()
      .delete(`/api/v1/expenses/${expense.id}`)
      .set(bearer(account.accessToken))
      .send({ reason: 'Entered twice' });

    const response = await historyOf(account, expense.id);
    expect(response.body.data[0]).toMatchObject({ action: 'deleted', reason: 'Entered twice' });
  });

  it('shows photo changes as lists of ids', async () => {
    const account = await registerUser();
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id);
    const { uploadAttachment } = await import('./helpers/api.js');
    const replacement = await uploadAttachment(account, trip.id, 'gallery');

    await api()
      .patch(`/api/v1/expenses/${expense.id}`)
      .set(bearer(account.accessToken))
      .send({ version: 1, attachmentIds: [replacement.id] });

    const response = await historyOf(account, expense.id);
    expect(response.body.data[0].changes).toContainEqual({
      field: 'attachmentIds',
      from: [expense.attachments[0].id],
      to: [replacement.id],
    });
  });

  it('is readable by any member of the trip', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const expense = await addExpense(admin, trip.id);

    expect((await historyOf(friend, expense.id)).status).toBe(200);
  });

  it('answers 404 for somebody outside the trip', async () => {
    const owner = await registerUser();
    const trip = await tripWithMembers(owner, []);
    const expense = await addExpense(owner, trip.id);
    const stranger = await registerUser();

    const response = await historyOf(stranger, expense.id);
    expect(response.status).toBe(404);
    expect(response.body.error.code).toBe('NOT_FOUND');
  });

  it('needs a token', async () => {
    const owner = await registerUser();
    const trip = await tripWithMembers(owner, []);
    const expense = await addExpense(owner, trip.id);

    expect((await api().get(`/api/v1/expenses/${expense.id}/history`)).status).toBe(401);
  });
});

describe('POST /expenses/:expenseId/comments (endpoint 38)', () => {
  it('adds a comment and returns the new entry', async () => {
    const account = await registerUser({ name: 'Kshitiz' });
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id);

    const response = await comment(account, expense.id, { text: 'Bill photo is blurred' });

    expect(response.status).toBe(201);
    expect(response.body.data).toMatchObject({
      action: 'commented',
      actor: { id: account.id, name: 'Kshitiz' },
      comment: 'Bill photo is blurred',
      reason: null,
      changes: [],
    });
  });

  it('shows up at the top of the history', async () => {
    const account = await registerUser();
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id);

    await comment(account, expense.id, { text: 'First' });
    await comment(account, expense.id, { text: 'Second' });

    const response = await historyOf(account, expense.id);
    expect(response.body.data.map((entry) => entry.action)).toEqual([
      'commented',
      'commented',
      'created',
    ]);
    expect(response.body.data[0].comment).toBe('Second');
  });

  it('leaves the expense itself untouched', async () => {
    const account = await registerUser();
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id);

    await comment(account, expense.id, { text: 'Just a note' });

    const after = await api()
      .get(`/api/v1/expenses/${expense.id}`)
      .set(bearer(account.accessToken));
    expect(after.body.data.version).toBe(expense.version);
    expect(after.body.data.isEdited).toBe(false);
    expect(after.body.data.status).toBe(expense.status);
  });

  it('is open to any active member, not just the recorder', async () => {
    const admin = await registerUser();
    const other = await registerUser();
    const trip = await tripWithMembers(admin, [other]);
    const expense = await addExpense(admin, trip.id, {
      split: { method: 'equal', participants: [{ userId: admin.id }] },
    });

    const response = await comment(other, expense.id, { text: 'I was there too' });
    expect(response.status).toBe(201);
  });

  it.each([
    ['empty text', { text: '' }],
    ['whitespace only', { text: '   ' }],
    ['no text at all', {}],
    ['an unknown field', { text: 'ok', action: 'confirmed' }],
  ])('refuses %s', async (_label, body) => {
    const account = await registerUser();
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id);

    const response = await comment(account, expense.id, body);
    expect(response.status).toBe(400);
  });

  it('answers 404 for somebody outside the trip', async () => {
    const owner = await registerUser();
    const trip = await tripWithMembers(owner, []);
    const expense = await addExpense(owner, trip.id);
    const stranger = await registerUser();

    const response = await comment(stranger, expense.id, { text: 'Nosy' });
    expect(response.status).toBe(404);
  });

  it('needs a token', async () => {
    const owner = await registerUser();
    const trip = await tripWithMembers(owner, []);
    const expense = await addExpense(owner, trip.id);

    const response = await api()
      .post(`/api/v1/expenses/${expense.id}/comments`)
      .send({ text: 'Anonymous' });
    expect(response.status).toBe(401);
  });
});
