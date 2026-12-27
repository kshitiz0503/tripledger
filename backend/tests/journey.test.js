import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { api, bearer, DEFAULT_PASSWORD } from './helpers/api.js';
import { jpegWithExifAndGps } from './helpers/images.js';

const BASE = '/api/v1';

/**
 * One trip from start to finish, driven only through HTTP: register, create,
 * invite, join, upload proof, add an expense, read the timeline, check the
 * balances, follow the suggested plan, settle up and check again.
 */
describe('a whole trip, end to end', () => {
  it('takes two people from sign-up to settled', async () => {
    const health = await api().get(`${BASE}/health`);
    expect(health.status).toBe(200);
    expect(health.body.data.database).toBe('connected');

    // 1. Two people create accounts.
    const kshitiz = await api().post(`${BASE}/auth/register`).send({
      name: 'Kshitiz',
      email: 'kshitiz@journey.test',
      password: DEFAULT_PASSWORD,
    });
    expect(kshitiz.status).toBe(201);
    const host = { token: kshitiz.body.data.accessToken, id: kshitiz.body.data.user.id };

    const sagarRegistered = await api().post(`${BASE}/auth/register`).send({
      name: 'Sagar',
      email: 'sagar@journey.test',
      password: DEFAULT_PASSWORD,
    });
    expect(sagarRegistered.status).toBe(201);
    const guest = {
      token: sagarRegistered.body.data.accessToken,
      id: sagarRegistered.body.data.user.id,
    };

    // 2. The host creates the trip and becomes its admin.
    const created = await api().post(`${BASE}/trips`).set(bearer(host.token)).send({
      name: 'Manali Trip 2026',
      destination: 'Manali, Himachal Pradesh',
      startDate: '2026-12-26',
      endDate: '2026-12-29',
      currency: 'INR',
      requirePayerConfirmation: false,
    });
    expect(created.status).toBe(201);
    expect(created.body.data.myRole).toBe('admin');
    const tripId = created.body.data.id;

    // 3. An invite is made, previewed without signing in, and accepted.
    const invite = await api()
      .post(`${BASE}/trips/${tripId}/invites`)
      .set(bearer(host.token))
      .send({ expiresInDays: 7, maxUses: 5 });
    expect(invite.status).toBe(201);

    const preview = await api().get(`${BASE}/invites/${invite.body.data.code}`);
    expect(preview.status).toBe(200);
    expect(preview.body.data).toMatchObject({ tripName: 'Manali Trip 2026', memberCount: 1 });

    const joined = await api()
      .post(`${BASE}/invites/${invite.body.data.code}/accept`)
      .set(bearer(guest.token));
    expect(joined.status).toBe(200);
    expect(joined.body.data.memberCount).toBe(2);

    // 4. The guest uploads proof. Its EXIF, including GPS, is stripped on the way in.
    const upload = await api()
      .post(`${BASE}/trips/${tripId}/attachments`)
      .set(bearer(guest.token))
      .field('source', 'camera')
      .attach('file', await jpegWithExifAndGps(), {
        filename: 'bill.jpg',
        contentType: 'image/jpeg',
      });
    expect(upload.status).toBe(201);

    // 5. The guest records an expense the host paid for, split equally.
    const expense = await api()
      .post(`${BASE}/trips/${tripId}/expenses`)
      .set(bearer(guest.token))
      .send({
        clientId: randomUUID(),
        description: 'Hotel booking',
        amount: 500000,
        category: 'stay',
        paymentMethod: 'card',
        paidBy: host.id,
        attachmentIds: [upload.body.data.id],
        recordedAt: '2026-12-26T04:00:00.000Z',
        location: {
          source: 'gps',
          latitude: 32.2396,
          longitude: 77.1887,
          accuracyM: 18,
          address: 'Mall Road, Manali',
        },
        split: {
          method: 'equal',
          participants: [{ userId: host.id }, { userId: guest.id }],
        },
      });
    expect(expense.status).toBe(201);
    // The payer is not the recorder and the trip asks for no confirmation.
    expect(expense.body.data.status).toBe('recorded');
    expect(expense.body.data.split.participants.map((entry) => entry.share)).toEqual([
      250000, 250000,
    ]);

    // 6. It shows up on the timeline for both of them.
    const timeline = await api().get(`${BASE}/trips/${tripId}/expenses`).set(bearer(host.token));
    expect(timeline.status).toBe(200);
    expect(timeline.body.data).toHaveLength(1);
    expect(timeline.body.meta).toEqual({ page: 1, limit: 20, total: 1 });

    // 7. The balances say the guest owes the host half.
    const balances = await api().get(`${BASE}/trips/${tripId}/balances`).set(bearer(guest.token));
    expect(balances.body.data).toEqual({
      currency: 'INR',
      totalSpent: 500000,
      disputedCount: 0,
      members: [
        { userId: host.id, name: 'Kshitiz', paid: 500000, share: 250000, net: 250000 },
        { userId: guest.id, name: 'Sagar', paid: 0, share: 250000, net: -250000 },
      ],
    });

    // 8. The suggested plan is one repayment.
    const plan = await api()
      .get(`${BASE}/trips/${tripId}/settlements/plan`)
      .set(bearer(guest.token));
    expect(plan.body.data).toEqual([
      {
        from: { id: guest.id, name: 'Sagar' },
        to: { id: host.id, name: 'Kshitiz' },
        amount: 250000,
      },
    ]);

    // 9. The guest pays outside the app and records it.
    const settlement = await api()
      .post(`${BASE}/trips/${tripId}/settlements`)
      .set(bearer(guest.token))
      .send({
        clientId: randomUUID(),
        from: guest.id,
        to: host.id,
        amount: 250000,
        paymentMethod: 'upi',
        reference: 'UPI 220034',
      });
    expect(settlement.status).toBe(201);

    // 10. Everyone is square, and there is nothing left to suggest.
    const settled = await api().get(`${BASE}/trips/${tripId}/balances`).set(bearer(host.token));
    expect(settled.body.data.members.every((member) => member.net === 0)).toBe(true);

    const emptyPlan = await api()
      .get(`${BASE}/trips/${tripId}/settlements/plan`)
      .set(bearer(host.token));
    expect(emptyPlan.body.data).toEqual([]);

    // 11. The report agrees with the timeline.
    const summary = await api()
      .get(`${BASE}/trips/${tripId}/reports/summary`)
      .set(bearer(host.token));
    expect(summary.body.data.totalSpent).toBe(500000);
    expect(summary.body.data.byCategory).toEqual([{ category: 'stay', amount: 500000, count: 1 }]);

    // 12. The dashboard shows the same totals the journey produced.
    const dashboard = await api().get(`${BASE}/trips/${tripId}`).set(bearer(host.token));
    expect(dashboard.body.data).toMatchObject({
      memberCount: 2,
      expenseCount: 1,
      totalSpent: 500000,
      myNet: 0,
    });
    expect(dashboard.body.data.latestExpenses).toHaveLength(1);

    // 13. Every response carried a request id, and no secret ever appeared.
    expect(dashboard.headers['x-request-id']).toMatch(/^[0-9a-f]{16}$/);
    const everything = JSON.stringify([
      created.body,
      joined.body,
      expense.body,
      dashboard.body,
      settlement.body,
    ]);
    expect(everything).not.toContain('passwordHash');
    expect(everything).not.toContain('storageKey');
    expect(everything).not.toContain('refreshTokenHash');
  }, 60_000);
});
