import mongoose from 'mongoose';
import { LIMITS } from '../../config/constants.js';

const inviteSchema = new mongoose.Schema(
  {
    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', required: true },
    code: { type: String, required: true },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    expiresAt: { type: Date, required: true },
    maxUses: { type: Number, required: true, default: LIMITS.INVITE_DEFAULT_MAX_USES },
    uses: { type: Number, required: true, default: 0 },
    revokedAt: { type: Date, default: null },
  },
  { timestamps: true, versionKey: false },
);

inviteSchema.index({ code: 1 }, { unique: true });
inviteSchema.index({ tripId: 1 });

export const Invite = mongoose.model('Invite', inviteSchema);
