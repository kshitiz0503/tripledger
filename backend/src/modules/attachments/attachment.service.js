import mongoose from 'mongoose';
import * as memberService from '../members/member.service.js';
import * as tripService from '../trips/trip.service.js';
import { storage } from '../../providers/storage/index.js';
import { ApiError } from '../../shared/ApiError.js';
import {
  randomStorageKey,
  signedAttachmentUrl,
  verifyAttachmentAccess,
} from '../../shared/crypto.js';
import { withTransaction } from '../../shared/transaction.js';
import { Attachment } from './attachment.model.js';
import { processImage } from './image.js';

export const upload = async ({ trip, userId, file, source, capturedAt }) => {
  if (!file?.buffer) {
    throw ApiError.validation('Attach one image in the `file` field.', { file: 'Required' });
  }

  const image = await processImage(file.buffer);
  const storageKey = randomStorageKey(image.format);
  await storage.put({ key: storageKey, body: image.body });

  try {
    return await Attachment.create({
      tripId: trip._id,
      uploadedBy: userId,
      storageKey,
      mimeType: image.mimeType,
      size: image.size,
      source,
      capturedAt: capturedAt ? new Date(capturedAt) : image.capturedAt,
      capturedAtSource: capturedAt ? 'client' : image.capturedAt ? 'exif' : null,
    });
  } catch (error) {
    // Never leave a stored file with no record pointing at it.
    await storage.remove(storageKey);
    throw error;
  }
};

const loadForMember = async ({ attachmentId, userId, withKey = false }) => {
  const query = Attachment.findById(attachmentId);
  if (withKey) query.select('+storageKey');

  const attachment = await query;
  if (!attachment) throw ApiError.notFound('Attachment');

  await memberService.assertActiveMembership({
    tripId: attachment.tripId,
    userId,
    what: 'Attachment',
  });
  return attachment;
};

export const signedUrlFor = async ({ attachmentId, userId }) => {
  const attachment = await loadForMember({ attachmentId, userId });
  return signedAttachmentUrl(attachment._id.toString());
};

/**
 * The signature is the only credential this path accepts, so a bad or expired
 * one answers 404 rather than confirming that the photo exists.
 */
export const readSignedFile = async ({ attachmentId, expires, signature }) => {
  if (!verifyAttachmentAccess(attachmentId, expires, signature)) {
    throw ApiError.notFound('Attachment');
  }

  const attachment = await Attachment.findById(attachmentId).select('+storageKey');
  if (!attachment) throw ApiError.notFound('Attachment');

  return { attachment, body: await storage.get(attachment.storageKey) };
};

/**
 * API.md §3.5 rule 3: the photos must belong to this trip and not already be in
 * use elsewhere. Anything else is a 400 naming the field, never a silent drop.
 *
 * The uploader is checked only for photos being *added*. A photo already on this
 * expense stays whoever uploaded it, because the payer and admins may edit an
 * expense they did not record and API.md §3.5 makes them resend the full list.
 */
export const claimForExpense = async ({ attachmentIds, tripId, userId, expenseId, session }) => {
  const unique = [...new Set(attachmentIds.map(String))];

  const found = await Attachment.find({
    _id: mongoose.trusted({ $in: unique }),
    tripId,
  }).session(session ?? null);

  const byId = new Map(found.map((attachment) => [String(attachment._id), attachment]));

  const usable = (attachment) => {
    if (!attachment) return false;
    if (attachment.coverTripId) return false;
    if (expenseId && String(attachment.expenseId) === String(expenseId)) return true;
    return !attachment.expenseId && String(attachment.uploadedBy) === String(userId);
  };

  if (unique.some((id) => !usable(byId.get(id)))) {
    throw ApiError.validation('Check the highlighted fields.', {
      attachmentIds: 'Use photos from this trip that you uploaded and that are not already in use.',
    });
  }

  // The write carries the guard, not just the read above: a cover being claimed
  // at the same moment would otherwise slip between the two. Anything that no
  // longer matches is counted and refused.
  const claimed = await Attachment.updateMany(
    {
      _id: mongoose.trusted({ $in: unique }),
      coverTripId: null,
      $or: [{ expenseId: null }, { expenseId: new mongoose.Types.ObjectId(String(expenseId)) }],
    },
    { $set: { expenseId } },
    { session },
  );

  if (claimed.matchedCount !== unique.length) {
    throw ApiError.validation('Check the highlighted fields.', {
      attachmentIds: 'Use photos from this trip that you uploaded and that are not already in use.',
    });
  }

  return unique.map((id) => byId.get(id));
};

/** A released cover becomes an ordinary unused upload again. */
const releaseCover = ({ tripId, exceptId, session }) => {
  const filter = { coverTripId: tripId };
  if (exceptId) {
    filter._id = mongoose.trusted({ $ne: new mongoose.Types.ObjectId(String(exceptId)) });
  }
  return Attachment.updateMany(filter, { $set: { coverTripId: null } }, { session });
};

/**
 * Sets or clears a trip's cover. One transaction, and the claim is a conditional
 * update, so a photo can never end up as both a cover and an expense's proof:
 * whichever write lands second finds the filter no longer matches.
 *
 * Re-sending the id that is already the cover succeeds whoever uploaded it, so
 * an admin can save the trip form without owning the photo.
 */
export const applyTripCover = ({ trip, userId, attachmentId }) =>
  withTransaction(async (session) => {
    if (attachmentId === null) {
      await releaseCover({ tripId: trip._id, session });
      await tripService.setCoverAttachment({ trip, attachmentId: null, session });
      return null;
    }

    const unchanged = String(trip.coverAttachmentId ?? '') === String(attachmentId);

    const claimed = await Attachment.findOneAndUpdate(
      unchanged
        ? { _id: attachmentId, tripId: trip._id, coverTripId: trip._id }
        : {
            _id: attachmentId,
            tripId: trip._id,
            uploadedBy: userId,
            expenseId: null,
            coverTripId: null,
          },
      { $set: { coverTripId: trip._id } },
      { returnDocument: 'after', session },
    );

    if (!claimed) {
      throw ApiError.validation('Check the highlighted fields.', {
        coverAttachmentId:
          'Use a photo you uploaded to this trip that is not attached to an expense.',
      });
    }

    await releaseCover({ tripId: trip._id, exceptId: claimed._id, session });
    await tripService.setCoverAttachment({ trip, attachmentId: claimed._id, session });

    return claimed;
  });

export const listForExpenses = (expenseIds) =>
  Attachment.find({ expenseId: mongoose.trusted({ $in: expenseIds }) });

export const listByIds = (attachmentIds) =>
  Attachment.find({ _id: mongoose.trusted({ $in: attachmentIds.map(String) }) });

/**
 * Deletes uploads nothing is using — neither an expense's proof nor a trip's
 * cover — together with their stored files. The age comes from `updatedAt`, so
 * a cover released a moment ago starts its week again rather than vanishing
 * tonight. Called by `scripts/cleanupOrphanAttachments.js`.
 */
export const removeOrphans = async ({ olderThan }) => {
  const orphans = await Attachment.find({
    expenseId: null,
    coverTripId: null,
    updatedAt: mongoose.trusted({ $lt: olderThan }),
  }).select('+storageKey');

  for (const attachment of orphans) {
    await storage.remove(attachment.storageKey);
    await attachment.deleteOne();
  }

  return orphans.length;
};

export const remove = async ({ attachmentId, userId }) => {
  const attachment = await loadForMember({ attachmentId, userId, withKey: true });

  // This route is addressed by the attachment's own id, so it never passes
  // through `tripAccess` and has to check the archived rule itself.
  tripService.assertNotArchived(await tripService.findById(attachment.tripId));

  if (String(attachment.uploadedBy) !== String(userId)) throw ApiError.forbidden();
  if (attachment.expenseId) {
    throw ApiError.conflict('That photo is already attached to an expense.');
  }
  if (attachment.coverTripId) {
    throw ApiError.conflict('That photo is the trip cover. Choose another cover first.');
  }

  await attachment.deleteOne();
  await storage.remove(attachment.storageKey);
};
