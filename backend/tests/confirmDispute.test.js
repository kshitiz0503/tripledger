import { describe, expect, it } from 'vitest';
import { Expense } from '../src/modules/expenses/expense.model.js';
import { ExpenseHistory } from '../src/modules/history/history.model.js';
import { addExpense, api, bearer, registerUser, tripWithMembers } from './helpers/api.js';

/** A trip that asks payers to confirm, with an expense the admin recorded for the payer. */
const pendingExpense = async () => {
  const admin = await registerUser({ name: 'Kshitiz' });
  const payer = await registerUser({ name: 'Sagar' });
  const other = await registerUser({ name: 'Mohit' });
  const trip = await tripWithMembers(admin, [payer, other], { requirePayerConfirmation: true });

  const expense = await addExpense(admin, trip.id, {
    description: 'Dinner',
    amount: 60000,
    paidBy: payer.id,
    split: {
      method: 'equal',
      participants: [{ userId: admin.id }, { userId: payer.id }],
    },
  });

  expect(expense.status).toBe('pending');
  return { admin, payer, other, trip, expense };
};

const confirm = (account, expenseId, body) => {
  const request = api()
    .post(`/api/v1/expenses/${expenseId}/confirm`)
    .set(bearer(account.accessToken));
  return body === undefined ? request : request.send(body);
};

const dispute = (account, expenseId, body) =>
  api().post(`/api/v1/expenses/${expenseId}/dispute`).set(bearer(account.accessToken)).send(body);

const historyFor = (expenseId) => ExpenseHistory.find({ expenseId }).sort({ createdAt: 1 });

describe('POST /expenses/:expenseId/confirm (endpoint 36)', () => {
  it('lets the payer confirm, and returns the expense', async () => {
    const { payer, expense } = await pendingExpense();

    const response = await confirm(payer, expense.id);

    expect(response.status).toBe(200);
    expect(response.body.data.status).toBe('confirmed');
    expect(response.body.data.id).toBe(expense.id);
    // Confirming is not editing.
    expect(response.body.data.isEdited).toBe(false);
  });

  it('works with no body at all', async () => {
    const { payer, expense } = await pendingExpense();

    const response = await api()
      .post(`/api/v1/expenses/${expense.id}/confirm`)
      .set(bearer(payer.accessToken));

    expect(response.status).toBe(200);
  });

  it('keeps the comment in the history', async () => {
    const { payer, expense } = await pendingExpense();

    await confirm(payer, expense.id, { comment: 'Yes, I paid' });

    const entries = await historyFor(expense.id);
    expect(entries.map((entry) => entry.action)).toEqual(['created', 'confirmed']);
    expect(entries[1].comment).toBe('Yes, I paid');
    expect(entries[1].reason).toBeNull();
    expect(String(entries[1].actorId)).toBe(payer.id);
  });

  it.each([
    ['the recorder', 'admin'],
    ['another member', 'other'],
  ])('refuses %s, because only the payer may confirm', async (_label, who) => {
    const people = await pendingExpense();

    const response = await confirm(people[who], people.expense.id);

    expect(response.status).toBe(403);
    expect(response.body.error.code).toBe('FORBIDDEN');
  });

  it('refuses an expense that is already confirmed', async () => {
    const { payer, expense } = await pendingExpense();
    await confirm(payer, expense.id);

    const again = await confirm(payer, expense.id);

    expect(again.status).toBe(409);
    expect(again.body.error.code).toBe('CONFLICT');
  });

  it('refuses an expense the payer recorded themselves, already confirmed', async () => {
    const account = await registerUser();
    const trip = await tripWithMembers(account, []);
    const expense = await addExpense(account, trip.id);
    expect(expense.status).toBe('confirmed');

    const response = await confirm(account, expense.id);
    expect(response.status).toBe(409);
  });

  it('refuses a deleted expense', async () => {
    const { admin, payer, expense } = await pendingExpense();
    await api()
      .delete(`/api/v1/expenses/${expense.id}`)
      .set(bearer(admin.accessToken))
      .send({ reason: 'Entered twice' });

    const response = await confirm(payer, expense.id);
    expect(response.status).toBe(409);
  });

  it('lets only one of two simultaneous confirmations through', async () => {
    const { payer, expense } = await pendingExpense();

    const results = await Promise.all([confirm(payer, expense.id), confirm(payer, expense.id)]);

    expect(results.filter((result) => result.status === 200)).toHaveLength(1);
    expect(results.filter((result) => result.status === 409)).toHaveLength(1);
    expect(await ExpenseHistory.countDocuments({ action: 'confirmed' })).toBe(1);
  });

  it('answers 404 for somebody outside the trip', async () => {
    const { expense } = await pendingExpense();
    const stranger = await registerUser();

    expect((await confirm(stranger, expense.id)).status).toBe(404);
  });

  it('needs a token', async () => {
    const { expense } = await pendingExpense();
    expect((await api().post(`/api/v1/expenses/${expense.id}/confirm`)).status).toBe(401);
  });
});

describe('POST /expenses/:expenseId/dispute (endpoint 37)', () => {
  it('lets the payer dispute with a reason', async () => {
    const { payer, expense } = await pendingExpense();

    const response = await dispute(payer, expense.id, {
      reason: 'wrong_amount',
      comment: 'The bill was 450',
    });

    expect(response.status).toBe(200);
    expect(response.body.data.status).toBe('disputed');

    const entries = await historyFor(expense.id);
    expect(entries[1].action).toBe('disputed');
    expect(entries[1].reason).toBe('wrong_amount');
    expect(entries[1].comment).toBe('The bill was 450');
  });

  it('lets the recorder, who is in the split, dispute', async () => {
    const { admin, expense } = await pendingExpense();

    const response = await dispute(admin, expense.id, { reason: 'duplicate' });

    expect(response.status).toBe(200);
    expect(response.body.data.status).toBe('disputed');
  });

  it('lets an admin who is not in the split dispute', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const payer = await registerUser({ name: 'Sagar' });
    const trip = await tripWithMembers(admin, [payer], { requirePayerConfirmation: true });
    const expense = await addExpense(payer, trip.id, {
      paidBy: payer.id,
      split: { method: 'equal', participants: [{ userId: payer.id }] },
    });

    const response = await dispute(admin, expense.id, { reason: 'not_payer' });
    expect(response.status).toBe(200);
  });

  it('refuses a member who is neither the payer, in the split, nor an admin', async () => {
    const { other, expense } = await pendingExpense();

    const response = await dispute(other, expense.id, { reason: 'duplicate' });

    expect(response.status).toBe(403);
  });

  it('needs a comment when the reason is other', async () => {
    const { payer, expense } = await pendingExpense();

    const without = await dispute(payer, expense.id, { reason: 'other' });
    expect(without.status).toBe(400);
    expect(without.body.error.fields).toHaveProperty('comment');

    const withComment = await dispute(payer, expense.id, {
      reason: 'other',
      comment: 'The photo is of a different bill',
    });
    expect(withComment.status).toBe(200);
  });

  it.each([['nonsense'], [''], ['WRONG_AMOUNT']])('refuses the reason %p', async (reason) => {
    const { payer, expense } = await pendingExpense();

    const response = await dispute(payer, expense.id, { reason });
    expect(response.status).toBe(400);
  });

  it('needs a reason', async () => {
    const { payer, expense } = await pendingExpense();

    const response = await dispute(payer, expense.id, {});
    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('reason');
  });

  it('refuses an expense that is already disputed', async () => {
    const { payer, expense } = await pendingExpense();
    await dispute(payer, expense.id, { reason: 'duplicate' });

    const again = await dispute(payer, expense.id, { reason: 'duplicate' });
    expect(again.status).toBe(409);
  });

  it('still counts in the balances, and shows in disputedCount', async () => {
    const { admin, payer, trip, expense } = await pendingExpense();
    const before = await api()
      .get(`/api/v1/trips/${trip.id}/balances`)
      .set(bearer(admin.accessToken));

    await dispute(payer, expense.id, { reason: 'wrong_amount' });

    const after = await api()
      .get(`/api/v1/trips/${trip.id}/balances`)
      .set(bearer(admin.accessToken));

    expect(after.body.data.members).toEqual(before.body.data.members);
    expect(after.body.data.totalSpent).toBe(before.body.data.totalSpent);
    expect(before.body.data.disputedCount).toBe(0);
    expect(after.body.data.disputedCount).toBe(1);
  });

  it('can be settled by the payer confirming afterwards', async () => {
    const { payer, expense } = await pendingExpense();
    await dispute(payer, expense.id, { reason: 'wrong_amount' });

    const confirmed = await confirm(payer, expense.id, { comment: 'Checked, it is right' });

    expect(confirmed.status).toBe(200);
    expect(confirmed.body.data.status).toBe('confirmed');

    const entries = await historyFor(expense.id);
    expect(entries.map((entry) => entry.action)).toEqual(['created', 'disputed', 'confirmed']);
  });

  it('can be filtered for on the timeline', async () => {
    const { admin, payer, trip, expense } = await pendingExpense();
    await dispute(payer, expense.id, { reason: 'duplicate' });

    const response = await api()
      .get(`/api/v1/trips/${trip.id}/expenses?status=disputed`)
      .set(bearer(admin.accessToken));

    expect(response.body.data.map((row) => row.id)).toEqual([expense.id]);
  });

  it('answers 404 for somebody outside the trip', async () => {
    const { expense } = await pendingExpense();
    const stranger = await registerUser();

    const response = await dispute(stranger, expense.id, { reason: 'duplicate' });
    expect(response.status).toBe(404);
  });
});

describe('history is still append-only', () => {
  it('never rewrites an earlier entry', async () => {
    const { payer, expense } = await pendingExpense();

    await dispute(payer, expense.id, { reason: 'wrong_amount', comment: 'first word' });
    await confirm(payer, expense.id, { comment: 'second word' });

    const entries = await historyFor(expense.id);
    expect(entries).toHaveLength(3);
    expect(entries[1].comment).toBe('first word');
    expect(entries[2].comment).toBe('second word');

    const expenseDoc = await Expense.findById(expense.id);
    expect(expenseDoc.status).toBe('confirmed');
  });
});
