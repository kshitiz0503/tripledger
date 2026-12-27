import mongoose from 'mongoose';

const loginCodeSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    // Hashed with argon2, exactly like a password, and `select: false` so it
    // cannot reach a presenter. A six-digit code is small enough that storing it
    // in the clear would hand every pending sign-in to anyone reading the data.
    codeHash: { type: String, required: true, select: false },
    attempts: { type: Number, required: true, default: 0 },
    consumedAt: { type: Date, default: null },
    expiresAt: { type: Date, required: true },
  },
  { timestamps: true, versionKey: false, collection: 'loginCodes' },
);

loginCodeSchema.index({ userId: 1, createdAt: -1 });
// Mongo removes the record once it expires, so nothing accumulates.
loginCodeSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });

export const LoginCode = mongoose.model('LoginCode', loginCodeSchema);
