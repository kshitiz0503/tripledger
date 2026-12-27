import mongoose from 'mongoose';
import {
  CATEGORIES,
  CURRENCY_PATTERN,
  EXPENSE_STATUSES,
  LIMITS,
  LOCATION_SOURCES,
  PAYMENT_METHODS,
  SPLIT_METHODS,
} from '../../config/constants.js';

/** Embedded, so a later membership change can never alter an old split. */
const participantSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    share: { type: Number, required: true, min: 0 },
  },
  { _id: false },
);

const locationSchema = new mongoose.Schema(
  {
    source: { type: String, enum: LOCATION_SOURCES, required: true },
    latitude: { type: Number, default: null },
    longitude: { type: Number, default: null },
    accuracyM: { type: Number, default: null },
    address: { type: String, default: null, maxlength: LIMITS.ADDRESS_MAX_LENGTH },
  },
  { _id: false },
);

const expenseSchema = new mongoose.Schema(
  {
    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', required: true },
    // Made on the phone. Replaying it must never create a second expense.
    clientId: { type: String, required: true },
    description: {
      type: String,
      required: true,
      trim: true,
      maxlength: LIMITS.DESCRIPTION_MAX_LENGTH,
    },
    amount: { type: Number, required: true, min: 1 },
    currency: { type: String, required: true, match: CURRENCY_PATTERN },
    category: { type: String, enum: CATEGORIES, required: true },
    paymentMethod: { type: String, enum: PAYMENT_METHODS, required: true },
    paidBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    // Always from the access token, never from a request body.
    addedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    status: { type: String, enum: EXPENSE_STATUSES, required: true },
    isEdited: { type: Boolean, default: false },
    // Optimistic concurrency for endpoint 33: a stale value is a 409.
    version: { type: Number, required: true, default: 1 },
    // The current proof set, in order. An attachment that a later edit replaced
    // keeps its `expenseId` so the history entry naming it still resolves.
    attachmentIds: {
      type: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Attachment' }],
      required: true,
    },
    location: { type: locationSchema, required: true },
    split: {
      method: { type: String, enum: SPLIT_METHODS, required: true },
      participants: { type: [participantSchema], required: true },
    },
    recordedAt: { type: Date, required: true },
    deletedAt: { type: Date, default: null },
  },
  // `serverCreatedAt` is the created timestamp itself, so the server clock is
  // the only thing that can set it.
  { timestamps: { createdAt: 'serverCreatedAt', updatedAt: 'updatedAt' }, versionKey: false },
);

expenseSchema.index({ tripId: 1, recordedAt: -1 });
expenseSchema.index({ addedBy: 1, clientId: 1 }, { unique: true });
expenseSchema.index({ tripId: 1, paidBy: 1 });
expenseSchema.index({ tripId: 1, amount: 1, category: 1 });
expenseSchema.index({ 'split.participants.userId': 1, recordedAt: -1 });

export const Expense = mongoose.model('Expense', expenseSchema);
