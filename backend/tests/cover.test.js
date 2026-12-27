import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { Attachment } from '../src/modules/attachments/attachment.model.js';
import * as attachmentService from '../src/modules/attachments/attachment.service.js';
import { Trip } from '../src/modules/trips/trip.model.js';
import {
  addExpense,
  api,
  bearer,
  createInvite,
  createTrip,
  expenseInput,
  registerUser,
  tripWithMembers,
  uploadAttachment,
} from './helpers/api.js';

const setCover = (account, tripId, coverAttachmentId) =>
  api()
    .patch(`/api/v1/trips/${tripId}`)
    .set(bearer(account.accessToken))
    .send({ coverAttachmentId });

const tripOf = (account, tripId) =>
  api().get(`/api/v1/trips/${tripId}`).set(bearer(account.accessToken));

const pathOf = (url) => url.replace(/^https?:\/\/[^/]+/, '');

describe('setting a cover (PATCH /trips/:tripId)', () => {
  it('sets it and shows it on the detail, the list and the invite preview', async () => {
    const admin = await registerUser({ name: 'Kshitiz' });
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const photo = await uploadAttachment(admin, trip.id);

    const patched = await setCover(admin, trip.id, photo.id);

    expect(patched.status).toBe(200);
    expect(patched.body.data.cover).toEqual({
      id: photo.id,
      url: expect.stringContaining(`/attachments/${photo.id}/file?expires=`),
      expiresAt: expect.any(String),
    });

    const detail = await tripOf(friend, trip.id);
    expect(detail.body.data.cover.id).toBe(photo.id);

    const list = await api().get('/api/v1/trips').set(bearer(friend.accessToken));
    expect(list.body.data[0].cover.id).toBe(photo.id);

    const invite = await createInvite(admin, trip.id);
    const preview = await api().get(`/api/v1/invites/${invite.code}`);
    expect(preview.body.data.cover.id).toBe(photo.id);
  });

  it('never leaks the storage key', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);

    const patched = await setCover(admin, trip.id, photo.id);
    const list = await api().get('/api/v1/trips').set(bearer(admin.accessToken));
    const invite = await createInvite(admin, trip.id);
    const preview = await api().get(`/api/v1/invites/${invite.code}`);

    for (const body of [patched.body, list.body, preview.body]) {
      expect(JSON.stringify(body)).not.toContain('storageKey');
      expect(JSON.stringify(body)).not.toContain('.jpeg');
    }
  });

  it('replaces one cover with another and frees the old photo', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const first = await uploadAttachment(admin, trip.id);
    const second = await uploadAttachment(admin, trip.id, 'gallery');

    await setCover(admin, trip.id, first.id);
    const replaced = await setCover(admin, trip.id, second.id);

    expect(replaced.body.data.cover.id).toBe(second.id);
    expect((await Attachment.findById(first.id)).coverTripId).toBeNull();
    expect(String((await Attachment.findById(second.id)).coverTripId)).toBe(trip.id);
    expect(String((await Trip.findById(trip.id)).coverAttachmentId)).toBe(second.id);
  });

  it('removes it with null', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, photo.id);

    const removed = await setCover(admin, trip.id, null);

    expect(removed.status).toBe(200);
    expect(removed.body.data.cover).toBeNull();
    expect((await Attachment.findById(photo.id)).coverTripId).toBeNull();
    expect((await Trip.findById(trip.id)).coverAttachmentId).toBeNull();
  });

  it('accepts the id that is already the cover, whoever uploaded it', async () => {
    const admin = await registerUser();
    const second = await registerUser();
    const trip = await tripWithMembers(admin, [second]);
    const photo = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, photo.id);

    await api()
      .patch(`/api/v1/trips/${trip.id}/members/${second.id}`)
      .set(bearer(admin.accessToken))
      .send({ role: 'admin' });

    // The other admin did not upload it, but it is already the cover.
    const response = await setCover(second, trip.id, photo.id);

    expect(response.status).toBe(200);
    expect(response.body.data.cover.id).toBe(photo.id);
  });

  it('leaves the cover alone when the field is absent', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, photo.id);

    const renamed = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set(bearer(admin.accessToken))
      .send({ name: 'Renamed trip', endDate: '2026-12-30' });

    expect(renamed.status).toBe(200);
    expect(renamed.body.data.name).toBe('Renamed trip');
    expect(renamed.body.data.endDate).toBe('2026-12-30');
    expect(renamed.body.data.cover.id).toBe(photo.id);
  });

  it('reports null for a trip with no cover', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    expect((await tripOf(admin, trip.id)).body.data.cover).toBeNull();

    const list = await api().get('/api/v1/trips').set(bearer(admin.accessToken));
    expect(list.body.data[0].cover).toBeNull();

    const invite = await createInvite(admin, trip.id);
    expect((await api().get(`/api/v1/invites/${invite.code}`)).body.data.cover).toBeNull();
  });

  it('is already null on a trip created before covers existed', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    // No migration: strip the field entirely, as an older document would be.
    await Trip.collection.updateOne(
      { _id: (await Trip.findById(trip.id))._id },
      { $unset: { coverAttachmentId: '' } },
    );

    const response = await tripOf(admin, trip.id);
    expect(response.status).toBe(200);
    expect(response.body.data.cover).toBeNull();
  });
});

describe('the cover link', () => {
  it('opens the photo with no token, and a forged signature gets 404', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    const { url } = (await setCover(admin, trip.id, photo.id)).body.data.cover;

    const opened = await api().get(pathOf(url));
    expect(opened.status).toBe(200);
    expect(opened.headers['content-type']).toBe('image/jpeg');

    const forged = await api().get(
      `${pathOf(url).replace(/signature=.*$/, '')}signature=${'a'.repeat(43)}`,
    );
    expect(forged.status).toBe(404);
  });
});

describe('who may change the cover', () => {
  it('refuses a member who is not an admin with 403', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const photo = await uploadAttachment(friend, trip.id);

    const response = await setCover(friend, trip.id, photo.id);

    expect(response.status).toBe(403);
    expect(response.body.error.code).toBe('FORBIDDEN');
  });

  it('answers 404 to somebody outside the trip', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    const stranger = await registerUser();

    const response = await setCover(stranger, trip.id, photo.id);

    expect(response.status).toBe(404);
    expect(response.body.error.code).toBe('NOT_FOUND');
  });
});

describe('which photo may be a cover', () => {
  const expectRefused = (response) => {
    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(response.body.error.fields).toHaveProperty('coverAttachmentId');
  };

  it('refuses a photo from another trip', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const other = await createTrip(admin, { name: 'Other trip' });
    const elsewhere = await uploadAttachment(admin, other.id);

    expectRefused(await setCover(admin, trip.id, elsewhere.id));
  });

  it('refuses a photo already used by an expense', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const expense = await addExpense(admin, trip.id);

    expectRefused(await setCover(admin, trip.id, expense.attachments[0].id));
  });

  it('refuses a photo somebody else uploaded', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const theirs = await uploadAttachment(friend, trip.id);

    expectRefused(await setCover(admin, trip.id, theirs.id));
  });

  it('refuses an id that does not exist', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    expectRefused(await setCover(admin, trip.id, '665f00000000000000000099'));
  });

  it('refuses an id that is not an id at all', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);

    const response = await setCover(admin, trip.id, 'not-an-id');
    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('coverAttachmentId');
  });

  it('changes nothing when the photo is refused', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const good = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, good.id);

    const response = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set(bearer(admin.accessToken))
      .send({ name: 'Should not stick', coverAttachmentId: '665f00000000000000000099' });

    expect(response.status).toBe(400);

    const after = await tripOf(admin, trip.id);
    expect(after.body.data.name).toBe('Manali Trip 2026');
    expect(after.body.data.cover.id).toBe(good.id);
  });
});

describe('a cover is in use, like an expense photo', () => {
  it('cannot be used as proof for an expense', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, photo.id);

    const body = await expenseInput(admin, trip.id, { attachmentIds: [photo.id] });
    const response = await api()
      .post(`/api/v1/trips/${trip.id}/expenses`)
      .set(bearer(admin.accessToken))
      .send(body);

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('attachmentIds');
  });

  it('cannot be added to an expense by an edit either', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const expense = await addExpense(admin, trip.id);
    const photo = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, photo.id);

    const response = await api()
      .patch(`/api/v1/expenses/${expense.id}`)
      .set(bearer(admin.accessToken))
      .send({ version: 1, attachmentIds: [expense.attachments[0].id, photo.id] });

    expect(response.status).toBe(400);
  });

  it('cannot be deleted', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, photo.id);

    const response = await api()
      .delete(`/api/v1/attachments/${photo.id}`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(409);
    expect(response.body.error.code).toBe('CONFLICT');
    expect(await Attachment.countDocuments({ _id: photo.id })).toBe(1);
  });

  it('can be deleted once it is no longer the cover', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    await setCover(admin, trip.id, photo.id);
    await setCover(admin, trip.id, null);

    const response = await api()
      .delete(`/api/v1/attachments/${photo.id}`)
      .set(bearer(admin.accessToken));

    expect(response.status).toBe(204);
  });

  it('lets only one of a simultaneous cover and expense claim win', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const photo = await uploadAttachment(admin, trip.id);
    const body = await expenseInput(admin, trip.id, {
      attachmentIds: [photo.id],
      clientId: randomUUID(),
    });

    const [asCover, asProof] = await Promise.all([
      setCover(admin, trip.id, photo.id),
      api().post(`/api/v1/trips/${trip.id}/expenses`).set(bearer(admin.accessToken)).send(body),
    ]);

    const wonAsCover = asCover.status === 200;
    const wonAsProof = asProof.status === 201;
    expect(wonAsCover || wonAsProof).toBe(true);
    expect(wonAsCover && wonAsProof).toBe(false);

    const stored = await Attachment.findById(photo.id);
    expect(Boolean(stored.coverTripId) && Boolean(stored.expenseId)).toBe(false);
  });
});

describe('the clean-up script and covers', () => {
  const ageBy = async (attachmentId, days) => {
    const when = new Date(Date.now() - days * 24 * 60 * 60 * 1000);
    await Attachment.collection.updateOne(
      { _id: (await Attachment.findById(attachmentId))._id },
      { $set: { createdAt: when, updatedAt: when } },
    );
  };

  const runCleanup = () =>
    attachmentService.removeOrphans({
      olderThan: new Date(Date.now() - 7 * 24 * 60 * 60 * 1000),
    });

  it('keeps a cover older than seven days and deletes an unused photo of the same age', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const cover = await uploadAttachment(admin, trip.id);
    const unused = await uploadAttachment(admin, trip.id, 'gallery');

    await setCover(admin, trip.id, cover.id);
    await ageBy(cover.id, 8);
    await ageBy(unused.id, 8);

    const removed = await runCleanup();

    expect(removed).toBe(1);
    expect(await Attachment.countDocuments({ _id: cover.id })).toBe(1);
    expect(await Attachment.countDocuments({ _id: unused.id })).toBe(0);
    expect((await tripOf(admin, trip.id)).body.data.cover.id).toBe(cover.id);
  });

  it('gives a just-replaced cover a fresh week', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const old = await uploadAttachment(admin, trip.id);
    const next = await uploadAttachment(admin, trip.id, 'gallery');

    await setCover(admin, trip.id, old.id);
    await ageBy(old.id, 30);
    // Replacing it touches the photo, so its week starts again from now.
    await setCover(admin, trip.id, next.id);

    expect(await runCleanup()).toBe(0);
    expect(await Attachment.countDocuments({ _id: old.id })).toBe(1);
  });

  it('still deletes a photo that was never used', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const unused = await uploadAttachment(admin, trip.id);
    await ageBy(unused.id, 8);

    expect(await runCleanup()).toBe(1);
  });

  it('never deletes an expense photo', async () => {
    const admin = await registerUser();
    const trip = await createTrip(admin);
    const expense = await addExpense(admin, trip.id);
    await ageBy(expense.attachments[0].id, 40);

    expect(await runCleanup()).toBe(0);
  });
});
