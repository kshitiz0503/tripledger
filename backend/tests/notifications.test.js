import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { Notification } from '../src/modules/notifications/notification.model.js';
import {
  addExpense,
  api,
  bearer,
  createInvite,
  createTrip,
  expenseInput,
  joinTrip,
  registerUser,
  tripWithMembers,
  uploadAttachment,
} from './helpers/api.js';

const inbox = (account, query = '') =>
  api().get(`/api/v1/notifications${query}`).set(bearer(account.accessToken));

const typesFor = async (account) => (await inbox(account)).body.data.map((row) => row.type);

const latestFor = async (account) => (await inbox(account)).body.data[0] ?? null;

const badge = async (account) =>
  (await api().get('/api/v1/notifications/unread-count').set(bearer(account.accessToken))).body.data
    .unreadCount;

const mute = (account, tripId, muted) =>
  api()
    .patch(`/api/v1/trips/${tripId}/notifications`)
    .set(bearer(account.accessToken))
    .send({ muted });

const clear = () => Notification.deleteMany({});

/** Kshitiz is the admin; Sagar and Rahul are members. */
const party = async ({ requirePayerConfirmation = false } = {}) => {
  const kshitiz = await registerUser({ name: 'Kshitiz' });
  const sagar = await registerUser({ name: 'Sagar' });
  const rahul = await registerUser({ name: 'Rahul' });
  const trip = await tripWithMembers(kshitiz, [sagar, rahul], { requirePayerConfirmation });

  const everyone = {
    method: 'equal',
    participants: [{ userId: kshitiz.id }, { userId: sagar.id }, { userId: rahul.id }],
  };
  const pair = {
    method: 'equal',
    participants: [{ userId: kshitiz.id }, { userId: sagar.id }],
  };

  // Joining by invite is itself event 10, so the admin already has two
  // notifications by now. Event 10 has its own test; clear them here so each
  // test below starts from an empty inbox.
  await clear();

  return { kshitiz, sagar, rahul, trip, everyone, pair };
};

describe('1. expense added', () => {
  it('tells every member of the trip, not only the split', async () => {
    const { kshitiz, sagar, rahul, trip, pair } = await party();

    const expense = await addExpense(kshitiz, trip.id, {
      description: 'Hotel booking',
      amount: 600000,
      split: pair,
    });

    expect(await typesFor(kshitiz)).toEqual([]);

    // Sagar is in the split, so his own share travels with it.
    const forSagar = await latestFor(sagar);
    expect(forSagar).toMatchObject({
      type: 'expense_added',
      tripId: trip.id,
      tripName: 'Manali Trip 2026',
      actor: { id: kshitiz.id, name: 'Kshitiz' },
      expenseId: expense.id,
      settlementId: null,
      readAt: null,
    });
    expect(forSagar.data).toMatchObject({
      description: 'Hotel booking',
      amount: 600000,
      currency: 'INR',
      share: 300000,
      isPayer: false,
      needsConfirmation: false,
    });

    // Rahul is a member but not in the split, so there is no share for him.
    const forRahul = await latestFor(rahul);
    expect(forRahul.type).toBe('expense_added');
    expect(forRahul.data.share).toBeNull();
  });

  it('tells the payer they were recorded as the payer, in one notification', async () => {
    const { kshitiz, sagar, trip, everyone } = await party();

    await addExpense(kshitiz, trip.id, {
      description: 'Dinner',
      amount: 60000,
      paidBy: sagar.id,
      split: everyone,
    });

    const forPayer = await inbox(sagar);
    expect(forPayer.body.data).toHaveLength(1);
    expect(forPayer.body.data[0].data).toMatchObject({
      isPayer: true,
      needsConfirmation: false,
      share: 20000,
    });
    expect(forPayer.body.data[0].message).toContain('recorded as paid by you');
  });

  it('says so when the payer must confirm, and still sends only one', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party({
      requirePayerConfirmation: true,
    });

    const expense = await addExpense(kshitiz, trip.id, {
      description: 'Hotel booking',
      amount: 600000,
      paidBy: sagar.id,
      split: everyone,
    });
    expect(expense.status).toBe('pending');

    const forPayer = await inbox(sagar);
    expect(forPayer.body.data).toHaveLength(1);
    expect(forPayer.body.data[0].data).toMatchObject({ isPayer: true, needsConfirmation: true });
    expect(forPayer.body.data[0].message).toContain('Is this right?');

    expect(await typesFor(rahul)).toEqual(['expense_added']);
    expect((await latestFor(rahul)).data.needsConfirmation).toBe(false);
  });

  it('writes nothing when the expense is refused', async () => {
    const { kshitiz, trip, everyone } = await party();

    await api()
      .post(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(kshitiz.accessToken))
      .send({ clientId: randomUUID(), description: 'Broken', split: everyone });

    expect(await Notification.countDocuments({})).toBe(0);
  });
});

describe('2. amount, payer or split changed', () => {
  it('tells everyone in the old split or the new one', async () => {
    const { kshitiz, sagar, rahul, trip, pair } = await party();
    const expense = await addExpense(kshitiz, trip.id, { description: 'Dinner', split: pair });
    await clear();

    // Sagar drops out, Rahul comes in.
    await api()
      .patch(`/api/v1/expenses/${expense.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({
        version: 1,
        split: { method: 'equal', participants: [{ userId: kshitiz.id }, { userId: rahul.id }] },
      });

    expect(await typesFor(sagar)).toEqual(['expense_edited']);
    expect(await typesFor(rahul)).toEqual(['expense_edited']);
    expect(await typesFor(kshitiz)).toEqual([]);
  });

  it('tells the old payer and the new one', async () => {
    const { kshitiz, sagar, rahul, trip, pair } = await party();
    // Rahul pays, but is not in the split.
    const expense = await addExpense(kshitiz, trip.id, { paidBy: rahul.id, split: pair });
    await clear();

    await api()
      .patch(`/api/v1/expenses/${expense.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ version: 1, paidBy: sagar.id, reason: 'Sagar paid after all' });

    // The old payer was not in the split, and still hears about it.
    expect(await typesFor(rahul)).toEqual(['expense_edited']);
    expect(await typesFor(sagar)).toEqual(['expense_edited']);
  });

  it('tells the new payer they must now confirm', async () => {
    const { kshitiz, sagar, trip, everyone } = await party({ requirePayerConfirmation: true });
    const expense = await addExpense(kshitiz, trip.id, { paidBy: kshitiz.id, split: everyone });
    await clear();

    await api()
      .patch(`/api/v1/expenses/${expense.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ version: 1, paidBy: sagar.id, reason: 'Sagar paid' });

    const forPayer = await latestFor(sagar);
    expect(forPayer.type).toBe('expense_edited');
    expect(forPayer.data).toMatchObject({ isPayer: true, needsConfirmation: true });
    expect(forPayer.message).toContain('Is this right?');
  });

  it.each([
    ['a description', { description: 'Dinner at the cafe' }],
    ['a category', { category: 'travel' }],
  ])('says nothing when only %s changed', async (_label, change) => {
    const { kshitiz, trip, everyone } = await party();
    const expense = await addExpense(kshitiz, trip.id, { split: everyone });
    await clear();

    const response = await api()
      .patch(`/api/v1/expenses/${expense.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ version: 1, ...change });

    expect(response.status).toBe(200);
    expect(await Notification.countDocuments({})).toBe(0);
  });
});

describe('3. expense confirmed', () => {
  it('tells the person who added it', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party({
      requirePayerConfirmation: true,
    });
    const expense = await addExpense(kshitiz, trip.id, { paidBy: sagar.id, split: everyone });
    await clear();

    await api()
      .post(`/api/v1/expenses/${expense.id}/confirm`)
      .set(bearer(sagar.accessToken))
      .send({});

    expect(await typesFor(kshitiz)).toEqual(['expense_confirmed']);
    expect(await typesFor(sagar)).toEqual([]);
    expect(await typesFor(rahul)).toEqual([]);
  });
});

describe('4. expense disputed', () => {
  it('tells the person who added it and the payer, with the reason', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party({
      requirePayerConfirmation: true,
    });
    const expense = await addExpense(kshitiz, trip.id, {
      description: 'Petrol',
      paidBy: sagar.id,
      split: everyone,
    });
    await clear();

    await api()
      .post(`/api/v1/expenses/${expense.id}/dispute`)
      .set(bearer(sagar.accessToken))
      .send({ reason: 'wrong_amount', comment: 'The bill was 450' });

    const forRecorder = await latestFor(kshitiz);
    expect(forRecorder.type).toBe('expense_disputed');
    expect(forRecorder.data.reason).toBe('wrong_amount');
    expect(forRecorder.message).toContain('wrong amount');

    // Sagar raised it, so hears nothing even though he is the payer.
    expect(await typesFor(sagar)).toEqual([]);
    expect(await typesFor(rahul)).toEqual([]);
  });

  it('tells both when an admin outside the pair raises it', async () => {
    const { kshitiz, sagar, rahul, trip, pair } = await party();
    const expense = await addExpense(sagar, trip.id, { paidBy: rahul.id, split: pair });
    await clear();

    await api()
      .post(`/api/v1/expenses/${expense.id}/dispute`)
      .set(bearer(kshitiz.accessToken))
      .send({ reason: 'duplicate' });

    expect(await typesFor(sagar)).toEqual(['expense_disputed']);
    expect(await typesFor(rahul)).toEqual(['expense_disputed']);
    expect(await typesFor(kshitiz)).toEqual([]);
  });
});

describe('5. comment added', () => {
  const comment = (account, expenseId, text) =>
    api()
      .post(`/api/v1/expenses/${expenseId}/comments`)
      .set(bearer(account.accessToken))
      .send({ text });

  it('tells the person who added it and the payer', async () => {
    const { kshitiz, sagar, rahul, trip, pair } = await party();
    const expense = await addExpense(kshitiz, trip.id, { paidBy: sagar.id, split: pair });
    await clear();

    await comment(rahul, expense.id, 'The photo is blurred');

    expect(await typesFor(kshitiz)).toEqual(['expense_commented']);
    expect(await typesFor(sagar)).toEqual(['expense_commented']);
    expect(await typesFor(rahul)).toEqual([]);
  });

  it('tells earlier commenters too', async () => {
    const { kshitiz, sagar, rahul, trip, pair } = await party();
    const expense = await addExpense(kshitiz, trip.id, { paidBy: kshitiz.id, split: pair });
    await comment(rahul, expense.id, 'First thought');
    await clear();

    // Sagar replies: Rahul commented earlier, so Rahul is told as well.
    await comment(sagar, expense.id, 'Second thought');

    expect(await typesFor(rahul)).toEqual(['expense_commented']);
    expect(await typesFor(kshitiz)).toEqual(['expense_commented']);
    expect(await typesFor(sagar)).toEqual([]);
  });

  it('tells a person once even when they added it, paid it and commented', async () => {
    const { kshitiz, sagar, trip, pair } = await party();
    const expense = await addExpense(kshitiz, trip.id, { paidBy: kshitiz.id, split: pair });
    await comment(kshitiz, expense.id, 'A note to self');
    await clear();

    await comment(sagar, expense.id, 'Replying');

    expect(await typesFor(kshitiz)).toEqual(['expense_commented']);
  });
});

describe('6. expense deleted', () => {
  it('tells everyone in its split and the payer, and still reads afterwards', async () => {
    const { kshitiz, sagar, rahul, trip, pair } = await party();
    const expense = await addExpense(kshitiz, trip.id, {
      description: 'Petrol',
      amount: 120000,
      paidBy: rahul.id,
      split: pair,
    });
    await clear();

    await api()
      .delete(`/api/v1/expenses/${expense.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ reason: 'Entered twice' });

    // Rahul paid but was not in the split; Sagar was in the split.
    expect(await typesFor(rahul)).toEqual(['expense_deleted']);
    const forSagar = await latestFor(sagar);
    expect(forSagar.type).toBe('expense_deleted');
    expect(forSagar.data).toMatchObject({ description: 'Petrol', amount: 120000, share: 60000 });
    expect(forSagar.message).toContain('Petrol');
    expect(await typesFor(kshitiz)).toEqual([]);

    // The expense is gone from the timeline, and the notification still reads.
    const timeline = await api()
      .get(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(sagar.accessToken));
    expect(timeline.body.data).toEqual([]);
    expect((await latestFor(sagar)).data.description).toBe('Petrol');
  });
});

describe('7 and 8. repayments', () => {
  const record = (actor, trip, from, to, amount = 25000) =>
    api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(actor.accessToken))
      .send({ clientId: randomUUID(), from: from.id, to: to.id, amount, paymentMethod: 'upi' });

  it('tells the other person when one of them records it', async () => {
    const { kshitiz, sagar, rahul, trip } = await party();

    const response = await record(sagar, trip, sagar, kshitiz, 25000);
    expect(response.status).toBe(201);

    const forOther = await latestFor(kshitiz);
    expect(forOther).toMatchObject({
      type: 'settlement_recorded',
      expenseId: null,
      settlementId: response.body.data.id,
    });
    expect(forOther.data.amount).toBe(25000);
    expect(await typesFor(sagar)).toEqual([]);
    expect(await typesFor(rahul)).toEqual([]);
  });

  it('tells both when somebody else records it', async () => {
    const { kshitiz, sagar, rahul, trip } = await party();

    await record(kshitiz, trip, sagar, rahul);

    expect(await typesFor(sagar)).toEqual(['settlement_recorded']);
    expect(await typesFor(rahul)).toEqual(['settlement_recorded']);
    expect(await typesFor(kshitiz)).toEqual([]);
  });

  it('tells the same people when it is cancelled', async () => {
    const { kshitiz, sagar, rahul, trip } = await party();
    const recorded = await record(kshitiz, trip, sagar, rahul);
    await clear();

    const response = await api()
      .delete(`/api/v1/settlements/${recorded.body.data.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ reason: 'Recorded by mistake' });
    expect(response.status).toBe(204);

    expect(await typesFor(sagar)).toEqual(['settlement_cancelled']);
    expect(await typesFor(rahul)).toEqual(['settlement_cancelled']);
    expect(await typesFor(kshitiz)).toEqual([]);
    expect((await latestFor(sagar)).settlementId).toBe(recorded.body.data.id);
  });

  it('writes nothing when the repayment is refused', async () => {
    const { kshitiz, sagar, trip } = await party();
    const stranger = await registerUser();

    const response = await record(kshitiz, trip, stranger, sagar);

    expect(response.status).toBe(400);
    expect(await Notification.countDocuments({})).toBe(0);
  });
});

describe('9 to 14. trips and members', () => {
  it('9. tells somebody added straight to a trip', async () => {
    const kshitiz = await registerUser({ name: 'Kshitiz' });
    const sagar = await registerUser({ name: 'Sagar' });
    await tripWithMembers(kshitiz, [sagar]);
    const second = await createTrip(kshitiz, { name: 'Goa Trip' });
    await clear();

    const response = await api()
      .post(`/api/v1/trips/${second.id}/members`)
      .set(bearer(kshitiz.accessToken))
      .send({ userId: sagar.id });
    expect(response.status).toBe(201);

    const forAdded = await latestFor(sagar);
    expect(forAdded).toMatchObject({
      type: 'member_added',
      tripId: second.id,
      tripName: 'Goa Trip',
    });
    expect(await typesFor(kshitiz)).toEqual([]);
  });

  it('10. tells the admins when somebody joins by invite', async () => {
    const kshitiz = await registerUser({ name: 'Kshitiz' });
    const sagar = await registerUser({ name: 'Sagar' });
    const rahul = await registerUser({ name: 'Rahul' });
    const trip = await tripWithMembers(kshitiz, [sagar]);
    await api()
      .patch(`/api/v1/trips/${trip.id}/members/${sagar.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ role: 'admin' });
    await clear();

    const invite = await createInvite(kshitiz, trip.id);
    await joinTrip(rahul, invite.code);

    expect(await typesFor(kshitiz)).toEqual(['member_joined']);
    expect(await typesFor(sagar)).toEqual(['member_joined']);
    expect(await typesFor(rahul)).toEqual([]);
  });

  it('11. tells the remaining admins when somebody leaves', async () => {
    const { kshitiz, sagar, rahul, trip } = await party();
    await clear();

    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${sagar.id}`)
      .set(bearer(sagar.accessToken));

    expect(await typesFor(kshitiz)).toEqual(['member_left']);
    expect(await typesFor(rahul)).toEqual([]);
    expect(await typesFor(sagar)).toEqual([]);
  });

  it('12. tells somebody made an admin', async () => {
    const { kshitiz, sagar, rahul, trip } = await party();
    await clear();

    await api()
      .patch(`/api/v1/trips/${trip.id}/members/${sagar.id}`)
      .set(bearer(kshitiz.accessToken))
      .send({ role: 'admin' });

    const promoted = await latestFor(sagar);
    expect(promoted).toMatchObject({ type: 'member_promoted' });
    expect(promoted.data.role).toBe('admin');
    expect(await typesFor(rahul)).toEqual([]);
    expect(await typesFor(kshitiz)).toEqual([]);
  });

  it('13. tells somebody removed, and gives them no access to the trip', async () => {
    const { kshitiz, sagar, trip } = await party();
    await clear();

    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${sagar.id}`)
      .set(bearer(kshitiz.accessToken));

    expect(await typesFor(sagar)).toEqual(['member_removed']);

    // The notification names the trip, and still opens nothing.
    expect((await latestFor(sagar)).tripName).toBe('Manali Trip 2026');
    for (const path of [`/trips/${trip.id}`, `/trips/${trip.id}/expenses`]) {
      const probe = await api().get(`/api/v1${path}`).set(bearer(sagar.accessToken));
      expect({ path, status: probe.status }).toEqual({ path, status: 404 });
    }
  });

  it('14. tells every member when the trip is archived', async () => {
    const { kshitiz, sagar, rahul, trip } = await party();
    await clear();

    await api().delete(`/api/v1/trips/${trip.id}`).set(bearer(kshitiz.accessToken));

    expect(await typesFor(sagar)).toEqual(['trip_archived']);
    expect(await typesFor(rahul)).toEqual(['trip_archived']);
    expect(await typesFor(kshitiz)).toEqual([]);
  });
});

describe('a member who has left is not notified again', () => {
  it('skips them on later events', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party();
    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${sagar.id}`)
      .set(bearer(kshitiz.accessToken));
    await clear();

    await addExpense(kshitiz, trip.id, {
      split: { method: 'equal', participants: [{ userId: kshitiz.id }, { userId: rahul.id }] },
    });
    expect(everyone.participants).toHaveLength(3);

    expect(await typesFor(sagar)).toEqual([]);
    expect(await typesFor(rahul)).toEqual(['expense_added']);
  });
});

describe('muting a trip', () => {
  it('reports the setting on the trip, and turns off', async () => {
    const { sagar, trip } = await party();

    const before = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(sagar.accessToken));
    expect(before.body.data.muted).toBe(false);

    const muted = await mute(sagar, trip.id, true);
    expect(muted.status).toBe(200);
    expect(muted.body.data).toEqual({ muted: true });

    const after = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(sagar.accessToken));
    expect(after.body.data.muted).toBe(true);

    await mute(sagar, trip.id, false);
    const unmuted = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(sagar.accessToken));
    expect(unmuted.body.data.muted).toBe(false);
  });

  it('is only for the person who set it', async () => {
    const { sagar, rahul, trip } = await party();
    await mute(sagar, trip.id, true);

    const theirs = await api().get(`/api/v1/trips/${trip.id}`).set(bearer(rahul.accessToken));
    expect(theirs.body.data.muted).toBe(false);
  });

  it('stops ordinary notifications', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party();
    await mute(sagar, trip.id, true);
    await clear();

    await addExpense(kshitiz, trip.id, { split: everyone });

    expect(await typesFor(sagar)).toEqual([]);
    expect(await typesFor(rahul)).toEqual(['expense_added']);
  });

  it('still lets an expense waiting for their confirmation through', async () => {
    const { kshitiz, sagar, trip, everyone } = await party({ requirePayerConfirmation: true });
    await mute(sagar, trip.id, true);
    await clear();

    await addExpense(kshitiz, trip.id, { paidBy: sagar.id, split: everyone });

    const forPayer = await latestFor(sagar);
    expect(forPayer.type).toBe('expense_added');
    expect(forPayer.data.needsConfirmation).toBe(true);
  });

  it('still lets a dispute on an expense they added through', async () => {
    const { kshitiz, sagar, trip, everyone } = await party();
    const expense = await addExpense(sagar, trip.id, { paidBy: kshitiz.id, split: everyone });
    await mute(sagar, trip.id, true);
    await clear();

    await api()
      .post(`/api/v1/expenses/${expense.id}/dispute`)
      .set(bearer(kshitiz.accessToken))
      .send({ reason: 'duplicate' });

    expect(await typesFor(sagar)).toEqual(['expense_disputed']);
  });

  it('still lets a dispute on an expense they paid through', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party();
    const expense = await addExpense(kshitiz, trip.id, { paidBy: sagar.id, split: everyone });
    await mute(sagar, trip.id, true);
    await clear();

    await api()
      .post(`/api/v1/expenses/${expense.id}/dispute`)
      .set(bearer(rahul.accessToken))
      .send({ reason: 'duplicate' });

    expect(await typesFor(sagar)).toEqual(['expense_disputed']);
  });

  it('still lets being removed through', async () => {
    const { kshitiz, sagar, trip } = await party();
    await mute(sagar, trip.id, true);
    await clear();

    await api()
      .delete(`/api/v1/trips/${trip.id}/members/${sagar.id}`)
      .set(bearer(kshitiz.accessToken));

    expect(await typesFor(sagar)).toEqual(['member_removed']);
  });

  it('silences an archived trip and a repayment', async () => {
    const { kshitiz, sagar, trip } = await party();
    await mute(sagar, trip.id, true);
    await clear();

    await api().post(`/api/v1/trips/${trip.id}/settlements`).set(bearer(kshitiz.accessToken)).send({
      clientId: randomUUID(),
      from: sagar.id,
      to: kshitiz.id,
      amount: 1000,
      paymentMethod: 'upi',
    });
    await api().delete(`/api/v1/trips/${trip.id}`).set(bearer(kshitiz.accessToken));

    expect(await typesFor(sagar)).toEqual([]);
  });

  it('refuses a body that is not a boolean, and anyone outside the trip', async () => {
    const { sagar, trip } = await party();
    const stranger = await registerUser();

    const bad = await mute(sagar, trip.id, 'yes');
    expect(bad.status).toBe(400);

    const outsider = await mute(stranger, trip.id, true);
    expect(outsider.status).toBe(404);
  });
});

describe('a retried request does not notify twice', () => {
  it('for an expense with the same clientId', async () => {
    const { kshitiz, sagar, trip, everyone } = await party();
    const body = await expenseInput(kshitiz, trip.id, { split: everyone });

    const first = await api()
      .post(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(kshitiz.accessToken))
      .send(body);
    const again = await api()
      .post(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(kshitiz.accessToken))
      .send(body);

    expect([first.status, again.status]).toEqual([201, 200]);
    expect(await typesFor(sagar)).toEqual(['expense_added']);
  });

  it('for a repayment with the same clientId', async () => {
    const { kshitiz, sagar, trip } = await party();
    const body = {
      clientId: randomUUID(),
      from: sagar.id,
      to: kshitiz.id,
      amount: 25000,
      paymentMethod: 'upi',
    };

    const first = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(sagar.accessToken))
      .send(body);
    const again = await api()
      .post(`/api/v1/trips/${trip.id}/settlements`)
      .set(bearer(sagar.accessToken))
      .send(body);

    expect([first.status, again.status]).toEqual([201, 200]);
    expect(await typesFor(kshitiz)).toEqual(['settlement_recorded']);
  });
});

describe('the unread count (endpoint 58)', () => {
  it('counts across every trip without loading the list', async () => {
    const { kshitiz, sagar, trip, everyone } = await party();
    const second = await createTrip(kshitiz, { name: 'Goa Trip' });
    await api()
      .post(`/api/v1/trips/${second.id}/members`)
      .set(bearer(kshitiz.accessToken))
      .send({ userId: sagar.id });

    await addExpense(kshitiz, trip.id, { split: everyone });
    const attachment = await uploadAttachment(kshitiz, second.id);
    await api()
      .post(`/api/v1/trips/${second.id}/expenses`)
      .set(bearer(kshitiz.accessToken))
      .send({
        clientId: randomUUID(),
        description: 'Beach lunch',
        amount: 20000,
        category: 'food',
        paymentMethod: 'upi',
        paidBy: kshitiz.id,
        attachmentIds: [attachment.id],
        location: { source: 'none' },
        split: { method: 'equal', participants: [{ userId: kshitiz.id }, { userId: sagar.id }] },
      });

    // member_added, plus one expense in each trip.
    expect(await badge(sagar)).toBe(3);
    expect(await badge(kshitiz)).toBe(0);
  });

  it('comes back from marking one read', async () => {
    const { kshitiz, sagar, trip, everyone } = await party();
    await addExpense(kshitiz, trip.id, { description: 'One', split: everyone });
    await addExpense(kshitiz, trip.id, { description: 'Two', split: everyone });

    const first = (await inbox(sagar)).body.data[0];
    const response = await api()
      .patch(`/api/v1/notifications/${first.id}/read`)
      .set(bearer(sagar.accessToken));

    expect(response.status).toBe(200);
    expect(response.body.data.unreadCount).toBe(1);
    expect(response.body.data.notification.readAt).toEqual(expect.any(String));
    expect(await badge(sagar)).toBe(1);
  });

  it('comes back from marking everything read', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party();
    await addExpense(kshitiz, trip.id, { description: 'One', split: everyone });
    await addExpense(kshitiz, trip.id, { description: 'Two', split: everyone });

    const response = await api()
      .patch('/api/v1/notifications/read-all')
      .set(bearer(sagar.accessToken));

    expect(response.body.data).toEqual({ read: 2, unreadCount: 0 });
    expect(await badge(sagar)).toBe(0);
    expect(await badge(rahul)).toBe(2);
  });

  it('needs a token', async () => {
    expect((await api().get('/api/v1/notifications/unread-count')).status).toBe(401);
  });
});

describe('nobody reads anybody else’s', () => {
  it('lists only my own, and refuses another person’s id', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party();
    await addExpense(kshitiz, trip.id, { split: everyone });

    const mine = await inbox(sagar);
    expect(mine.body.data).toHaveLength(1);
    expect(await Notification.countDocuments({})).toBe(2);

    const theirs = await api()
      .patch(`/api/v1/notifications/${mine.body.data[0].id}/read`)
      .set(bearer(rahul.accessToken));
    expect(theirs.status).toBe(404);

    // Untouched for the person it belongs to.
    expect(await badge(sagar)).toBe(1);
  });

  it('leaves another person’s unread when marking all read', async () => {
    const { kshitiz, sagar, rahul, trip, everyone } = await party();
    await addExpense(kshitiz, trip.id, { split: everyone });

    await api().patch('/api/v1/notifications/read-all').set(bearer(sagar.accessToken));

    expect(await badge(sagar)).toBe(0);
    expect(await badge(rahul)).toBe(1);
  });
});
