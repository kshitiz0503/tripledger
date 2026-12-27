import sharp from 'sharp';
import { describe, expect, it } from 'vitest';
import { Attachment } from '../src/modules/attachments/attachment.model.js';
import { signAttachmentAccess } from '../src/shared/crypto.js';
import { api, bearer, createTrip, registerUser, tripWithMembers } from './helpers/api.js';
import { jpegBuffer, jpegWithExifAndGps, pngBuffer, webpBuffer } from './helpers/images.js';

const uploadPhoto = async (account, tripId, buffer, options = {}) => {
  const request = api()
    .post(`/api/v1/trips/${tripId}/attachments`)
    .set(bearer(account.accessToken))
    .field('source', options.source ?? 'camera');

  if (options.capturedAt) request.field('capturedAt', options.capturedAt);

  return request.attach('file', buffer, {
    filename: options.filename ?? 'photo.jpg',
    contentType: options.contentType ?? 'image/jpeg',
  });
};

describe('POST /trips/:tripId/attachments (endpoint 26)', () => {
  it('accepts a photo and returns its record', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const response = await uploadPhoto(account, trip.id, await jpegBuffer());

    expect(response.status).toBe(201);
    expect(response.body.data).toEqual({
      id: expect.stringMatching(/^[0-9a-f]{24}$/),
      source: 'camera',
      mimeType: 'image/jpeg',
      size: expect.any(Number),
      uploadedAt: expect.any(String),
    });
  });

  it.each([
    ['png', pngBuffer, 'image/png'],
    ['webp', webpBuffer, 'image/webp'],
  ])('accepts a %s and reports the real type', async (_label, make, mimeType) => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const response = await uploadPhoto(account, trip.id, await make());

    expect(response.status).toBe(201);
    expect(response.body.data.mimeType).toBe(mimeType);
  });

  it('refuses a text file renamed .jpg', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const response = await uploadPhoto(account, trip.id, Buffer.from('not an image at all'));

    expect(response.status).toBe(415);
    expect(response.body.error.code).toBe('UNSUPPORTED_FILE');
    expect(await Attachment.countDocuments({})).toBe(0);
  });

  it('refuses a PDF even when it claims to be a JPEG', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const pdf = Buffer.from('%PDF-1.7\n1 0 obj\n<<>>\nendobj\ntrailer\n<<>>\n%%EOF');

    const response = await uploadPhoto(account, trip.id, pdf);

    expect(response.status).toBe(415);
  });

  it('never stores a response field for the storage key', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const response = await uploadPhoto(account, trip.id, await jpegBuffer());

    expect(JSON.stringify(response.body)).not.toContain('storageKey');
    const stored = await Attachment.findById(response.body.data.id);
    expect(stored.storageKey).toBeUndefined();
  });

  it('needs a source', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/attachments`)
      .set(bearer(account.accessToken))
      .attach('file', await jpegBuffer(), { filename: 'photo.jpg', contentType: 'image/jpeg' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('source');
  });

  it('refuses a source outside the fixed list', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const response = await uploadPhoto(account, trip.id, await jpegBuffer(), {
      source: 'scanner',
    });

    expect(response.status).toBe(400);
  });

  it('needs an actual file', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/attachments`)
      .set(bearer(account.accessToken))
      .field('source', 'camera');

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('file');
  });

  it('answers 404 for a trip the uploader is not in', async () => {
    const owner = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(owner);

    const response = await uploadPhoto(stranger, trip.id, await jpegBuffer());

    expect(response.status).toBe(404);
  });

  it('needs a token', async () => {
    const owner = await registerUser();
    const trip = await createTrip(owner);

    const response = await api()
      .post(`/api/v1/trips/${trip.id}/attachments`)
      .field('source', 'camera')
      .attach('file', await jpegBuffer(), { filename: 'photo.jpg' });

    expect(response.status).toBe(401);
  });
});

describe('photo cleaning (PLAN.md §4)', () => {
  const storedBytes = async (account, attachmentId) => {
    const signed = await api()
      .get(`/api/v1/attachments/${attachmentId}/url`)
      .set(bearer(account.accessToken));

    const path = signed.body.data.url.replace(/^https?:\/\/[^/]+/, '');
    const file = await api().get(path);
    expect(file.status).toBe(200);
    return file.body;
  };

  it('strips GPS and every other EXIF tag from the stored photo', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const original = await jpegWithExifAndGps();

    // The photo really does carry EXIF before it is uploaded.
    expect((await sharp(original).metadata()).exif).toBeInstanceOf(Buffer);

    const uploaded = await uploadPhoto(account, trip.id, original);
    expect(uploaded.status).toBe(201);

    const bytes = await storedBytes(account, uploaded.body.data.id);
    const metadata = await sharp(bytes).metadata();

    expect(metadata.exif).toBeUndefined();
    expect(bytes.includes(Buffer.from('GPS'))).toBe(false);
  });

  it('keeps the capture time it read from the metadata, marked as untrusted', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const uploaded = await uploadPhoto(account, trip.id, await jpegWithExifAndGps());

    const stored = await Attachment.findById(uploaded.body.data.id);
    expect(stored.capturedAt.toISOString()).toBe('2026-12-26T20:42:00.000Z');
    expect(stored.capturedAtSource).toBe('exif');
  });

  it('prefers the capture time the app sent', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const uploaded = await uploadPhoto(account, trip.id, await jpegWithExifAndGps(), {
      capturedAt: '2026-12-26T04:00:00.000Z',
    });

    const stored = await Attachment.findById(uploaded.body.data.id);
    expect(stored.capturedAt.toISOString()).toBe('2026-12-26T04:00:00.000Z');
    expect(stored.capturedAtSource).toBe('client');
  });

  it('shrinks an oversized photo to the stored limit', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);

    const uploaded = await uploadPhoto(
      account,
      trip.id,
      await jpegBuffer({ width: 3000, height: 1500 }),
    );

    const bytes = await storedBytes(account, uploaded.body.data.id);
    const metadata = await sharp(bytes).metadata();
    expect(metadata.width).toBe(2000);
    expect(metadata.height).toBe(1000);
  });
});

describe('GET /attachments/:attachmentId/url (endpoint 27)', () => {
  it('returns a link that works and then expires', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const uploaded = await uploadPhoto(account, trip.id, await jpegBuffer());
    const id = uploaded.body.data.id;

    const signed = await api()
      .get(`/api/v1/attachments/${id}/url`)
      .set(bearer(account.accessToken));

    expect(signed.status).toBe(200);
    expect(signed.body.data.expiresAt).toEqual(expect.any(String));

    const path = signed.body.data.url.replace(/^https?:\/\/[^/]+/, '');
    expect((await api().get(path)).status).toBe(200);

    // Correctly signed, but for a moment that has already passed.
    const past = Date.now() - 1000;
    const { signature, expires } = signAttachmentAccess(id, past);
    const expired = await api().get(
      `/api/v1/attachments/${id}/file?expires=${expires}&signature=${signature}`,
    );

    expect(expired.status).toBe(404);
  });

  it('refuses a tampered link', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const uploaded = await uploadPhoto(account, trip.id, await jpegBuffer());
    const id = uploaded.body.data.id;

    const future = Date.now() + 600_000;
    const { signature, expires } = signAttachmentAccess(id, future);

    const movedExpiry = await api().get(
      `/api/v1/attachments/${id}/file?expires=${future + 60_000}&signature=${signature}`,
    );
    expect(movedExpiry.status).toBe(404);

    const forged = await api().get(
      `/api/v1/attachments/${id}/file?expires=${expires}&signature=${'a'.repeat(43)}`,
    );
    expect(forged.status).toBe(404);

    const noSignature = await api().get(`/api/v1/attachments/${id}/file?expires=${expires}`);
    expect(noSignature.status).toBe(400);
  });

  it('lets any trip member view a photo somebody else uploaded', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const uploaded = await uploadPhoto(admin, trip.id, await jpegBuffer());

    const response = await api()
      .get(`/api/v1/attachments/${uploaded.body.data.id}/url`)
      .set(bearer(friend.accessToken));

    expect(response.status).toBe(200);
  });

  it('answers 404 for someone outside the trip', async () => {
    const owner = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(owner);
    const uploaded = await uploadPhoto(owner, trip.id, await jpegBuffer());

    const response = await api()
      .get(`/api/v1/attachments/${uploaded.body.data.id}/url`)
      .set(bearer(stranger.accessToken));

    expect(response.status).toBe(404);
  });
});

describe('DELETE /attachments/:attachmentId (endpoint 28)', () => {
  it('removes an upload that is not yet in use', async () => {
    const account = await registerUser();
    const trip = await createTrip(account);
    const uploaded = await uploadPhoto(account, trip.id, await jpegBuffer());

    const response = await api()
      .delete(`/api/v1/attachments/${uploaded.body.data.id}`)
      .set(bearer(account.accessToken));

    expect(response.status).toBe(204);
    expect(await Attachment.countDocuments({})).toBe(0);
  });

  it('stops a member deleting a photo somebody else uploaded', async () => {
    const admin = await registerUser();
    const friend = await registerUser();
    const trip = await tripWithMembers(admin, [friend]);
    const uploaded = await uploadPhoto(admin, trip.id, await jpegBuffer());

    const response = await api()
      .delete(`/api/v1/attachments/${uploaded.body.data.id}`)
      .set(bearer(friend.accessToken));

    expect(response.status).toBe(403);
  });

  it('answers 404 for someone outside the trip', async () => {
    const owner = await registerUser();
    const stranger = await registerUser();
    const trip = await createTrip(owner);
    const uploaded = await uploadPhoto(owner, trip.id, await jpegBuffer());

    const response = await api()
      .delete(`/api/v1/attachments/${uploaded.body.data.id}`)
      .set(bearer(stranger.accessToken));

    expect(response.status).toBe(404);
  });

  it('needs a token', async () => {
    const owner = await registerUser();
    const trip = await createTrip(owner);
    const uploaded = await uploadPhoto(owner, trip.id, await jpegBuffer());

    const response = await api().delete(`/api/v1/attachments/${uploaded.body.data.id}`);
    expect(response.status).toBe(401);
  });
});
