import mongoose from 'mongoose';
import { ATTACHMENT_SOURCES } from '../../config/constants.js';

const attachmentSchema = new mongoose.Schema(
  {
    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', required: true },
    expenseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Expense', default: null },
    // Set while this photo is a trip's cover. A photo may be an expense's proof
    // or a cover, never both, and this field is the document that concurrent
    // claims contend on, so the loser of a race fails instead of double-using it.
    coverTripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', default: null },
    uploadedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    // `select: false`, like `passwordHash`: the key names a private object and
    // must not be able to reach a response body by accident.
    storageKey: { type: String, required: true, select: false },
    mimeType: { type: String, required: true },
    size: { type: Number, required: true },
    source: { type: String, enum: ATTACHMENT_SOURCES, required: true },
    // Context, never proof: whoever took the photo controls both of these.
    capturedAt: { type: Date, default: null },
    capturedAtSource: { type: String, enum: ['client', 'exif'], default: null },
  },
  { timestamps: true, versionKey: false },
);

attachmentSchema.index({ expenseId: 1 });
attachmentSchema.index({ tripId: 1 });
attachmentSchema.index({ coverTripId: 1 });
// Finds the unused uploads the clean-up script deletes: neither proof nor cover,
// and untouched for long enough. `updatedAt` and not `createdAt`, so a cover that
// was just released starts its week again.
attachmentSchema.index({ expenseId: 1, coverTripId: 1, updatedAt: 1 });

export const Attachment = mongoose.model('Attachment', attachmentSchema);
