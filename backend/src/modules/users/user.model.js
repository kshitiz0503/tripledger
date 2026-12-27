import mongoose from 'mongoose';
import { CURRENCY_PATTERN, LIMITS } from '../../config/constants.js';

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: LIMITS.NAME_MAX_LENGTH },
    email: { type: String, lowercase: true, trim: true, default: undefined },
    phone: { type: String, trim: true, default: undefined },
    // `select: false` keeps the hash out of every query that does not ask for it
    // by name, so it cannot reach a presenter by accident.
    passwordHash: { type: String, required: true, select: false },
    preferences: {
      pushEnabled: { type: Boolean, default: true },
      askLocation: { type: Boolean, default: true },
      currency: { type: String, default: 'INR', match: CURRENCY_PATTERN },
    },
  },
  { timestamps: true, versionKey: false },
);

// Unique only when present: a user may register with an email, a phone, or both.
userSchema.index(
  { email: 1 },
  { unique: true, partialFilterExpression: { email: { $type: 'string' } } },
);
userSchema.index(
  { phone: 1 },
  { unique: true, partialFilterExpression: { phone: { $type: 'string' } } },
);

export const User = mongoose.model('User', userSchema);
