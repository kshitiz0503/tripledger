import mongoose from 'mongoose';
import { MEMBER_ROLES, MEMBER_STATUSES } from '../../config/constants.js';

const tripMemberSchema = new mongoose.Schema(
  {
    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', required: true },
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    role: { type: String, enum: MEMBER_ROLES, required: true, default: 'member' },
    status: { type: String, enum: MEMBER_STATUSES, required: true, default: 'active' },
    joinedAt: { type: Date, required: true, default: Date.now },
    // Per member, per trip. While true this person is skipped when
    // notifications are written, apart from the few the mute cannot silence.
    muted: { type: Boolean, required: true, default: false },
  },
  { timestamps: true, versionKey: false, collection: 'tripMembers' },
);

tripMemberSchema.index({ tripId: 1, userId: 1 }, { unique: true });
tripMemberSchema.index({ userId: 1, status: 1 });

export const TripMember = mongoose.model('TripMember', tripMemberSchema);
