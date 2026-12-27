import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { createApp } from '../../src/app.js';

export const app = createApp();

export const api = () => request(app);

export const bearer = (token) => ({ Authorization: `Bearer ${token}` });

export const DEFAULT_PASSWORD = 'correct-horse-battery-staple';

export const registerUser = async (overrides = {}) => {
  const unique = randomUUID().slice(0, 8);
  const payload = {
    name: overrides.name ?? `User ${unique}`,
    password: overrides.password ?? DEFAULT_PASSWORD,
  };
  if (overrides.phone === undefined) payload.email = overrides.email ?? `u-${unique}@example.com`;
  else payload.phone = overrides.phone;
  if (overrides.phone !== undefined && overrides.email) payload.email = overrides.email;

  const response = await api().post('/api/v1/auth/register').send(payload);
  if (response.status !== 201) {
    throw new Error(`register failed: ${response.status} ${JSON.stringify(response.body)}`);
  }

  return {
    ...response.body.data,
    id: response.body.data.user.id,
    password: payload.password,
    email: payload.email,
    phone: payload.phone,
    name: payload.name,
  };
};

export const TRIP_INPUT = {
  name: 'Manali Trip 2026',
  destination: 'Manali, Himachal Pradesh',
  startDate: '2026-12-26',
  endDate: '2026-12-29',
  currency: 'INR',
  requirePayerConfirmation: false,
};

const expectStatus = (response, status, what) => {
  if (response.status !== status) {
    throw new Error(`${what} failed: ${response.status} ${JSON.stringify(response.body)}`);
  }
  return response.body.data;
};

export const createTrip = async (account, overrides = {}) => {
  const response = await api()
    .post('/api/v1/trips')
    .set(bearer(account.accessToken))
    .send({ ...TRIP_INPUT, ...overrides });
  return expectStatus(response, 201, 'createTrip');
};

export const createInvite = async (admin, tripId, body = {}) => {
  const response = await api()
    .post(`/api/v1/trips/${tripId}/invites`)
    .set(bearer(admin.accessToken))
    .send(body);
  return expectStatus(response, 201, 'createInvite');
};

export const joinTrip = async (joiner, code) => {
  const response = await api()
    .post(`/api/v1/invites/${code}/accept`)
    .set(bearer(joiner.accessToken));
  return expectStatus(response, 200, 'joinTrip');
};

export const tripWithMembers = async (admin, joiners, overrides = {}) => {
  const trip = await createTrip(admin, overrides);
  const invite = await createInvite(admin, trip.id, { maxUses: Math.max(joiners.length, 1) });
  for (const joiner of joiners) await joinTrip(joiner, invite.code);
  return trip;
};

export const uploadAttachment = async (account, tripId, source = 'camera') => {
  const { jpegBuffer } = await import('./images.js');

  const response = await api()
    .post(`/api/v1/trips/${tripId}/attachments`)
    .set(bearer(account.accessToken))
    .field('source', source)
    .attach('file', await jpegBuffer(), { filename: 'photo.jpg', contentType: 'image/jpeg' });

  return expectStatus(response, 201, 'uploadAttachment');
};

export const expenseInput = async (account, tripId, overrides = {}) => {
  const attachment = overrides.attachmentIds
    ? null
    : await uploadAttachment(account, tripId, overrides.source ?? 'camera');

  const { source: _source, ...rest } = overrides;

  return {
    clientId: randomUUID(),
    description: 'Dinner',
    amount: 50000,
    category: 'food',
    paymentMethod: 'upi',
    paidBy: account.id,
    attachmentIds: attachment ? [attachment.id] : [],
    recordedAt: '2026-12-26T15:12:00.000Z',
    location: {
      source: 'gps',
      latitude: 32.253,
      longitude: 77.178,
      accuracyM: 12,
      address: 'Old Manali',
    },
    split: { method: 'equal', participants: [{ userId: account.id }] },
    ...rest,
  };
};

export const addExpense = async (account, tripId, overrides = {}) => {
  const body = await expenseInput(account, tripId, overrides);

  const response = await api()
    .post(`/api/v1/trips/${tripId}/expenses`)
    .set(bearer(account.accessToken))
    .send(body);

  return expectStatus(response, 201, 'addExpense');
};
