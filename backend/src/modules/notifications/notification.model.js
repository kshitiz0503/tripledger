import mongoose from 'mongoose';
import { LIMITS, NOTIFICATION_TYPES } from '../../config/constants.js';

/**
 * What the app needs to render the line and open the right screen, copied in
 * when the notification is written rather than joined on read. One about a
 * deleted expense still reads correctly, and renaming a trip does not rewrite
 * everything already sent.
 */
const detailsSchema = new mongoose.Schema(
  {
    description: { type: String, default: null, maxlength: LIMITS.DESCRIPTION_MAX_LENGTH },
    // Integer paise, like money everywhere else.
    amount: { type: Number, default: null },
    currency: { type: String, default: null },
    // The reader's own share, or null when they are not in the split.
    share: { type: Number, default: null },
    isPayer: { type: Boolean, default: false },
    // The payer has been asked to confirm this expense.
    needsConfirmation: { type: Boolean, default: false },
    reason: { type: String, default: null, maxlength: LIMITS.REASON_MAX_LENGTH },
    role: { type: String, default: null },
  },
  { _id: false },
);

const notificationSchema = new mongoose.Schema(
  {
    // Who will read it. Every query is scoped to this, because a notification is
    // only ever visible to the person it was written for.
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    type: { type: String, enum: NOTIFICATION_TYPES, required: true },
    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', required: true },
    tripName: { type: String, required: true, maxlength: LIMITS.NAME_MAX_LENGTH },
    actorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    actorName: { type: String, required: true, maxlength: LIMITS.NAME_MAX_LENGTH },
    // Whichever one the event concerns, so the app knows which screen to open.
    expenseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Expense', default: null },
    settlementId: { type: mongoose.Schema.Types.ObjectId, ref: 'Settlement', default: null },
    message: { type: String, required: true, maxlength: LIMITS.REASON_MAX_LENGTH },
    data: { type: detailsSchema, default: () => ({}) },
    readAt: { type: Date, default: null },
  },
  { timestamps: { createdAt: true, updatedAt: false }, versionKey: false },
);

notificationSchema.index({ userId: 1, createdAt: -1 });
// Counting the badge, and marking everything read, both filter on this.
notificationSchema.index({ userId: 1, readAt: 1 });

export const Notification = mongoose.model('Notification', notificationSchema);
