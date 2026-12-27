import mongoose from 'mongoose';
import { CURRENCY_PATTERN, LIMITS } from '../../config/constants.js';

const tripSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: LIMITS.NAME_MAX_LENGTH },
    destination: {
      type: String,
      required: true,
      trim: true,
      maxlength: LIMITS.ADDRESS_MAX_LENGTH,
    },
    // Plain `YYYY-MM-DD` strings, not Dates: a trip's start and end carry no time
    // of day, and storing them as instants would shift them across time zones.
    startDate: { type: String, required: true },
    endDate: { type: String, required: true },
    currency: { type: String, required: true, match: CURRENCY_PATTERN },
    ownerId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    requirePayerConfirmation: { type: Boolean, default: false },
    // Null on every trip that existed before covers, so no migration is needed.
    coverAttachmentId: { type: mongoose.Schema.Types.ObjectId, ref: 'Attachment', default: null },
    archivedAt: { type: Date, default: null },
  },
  { timestamps: true, versionKey: false },
);

tripSchema.index({ ownerId: 1 });

export const Trip = mongoose.model('Trip', tripSchema);
