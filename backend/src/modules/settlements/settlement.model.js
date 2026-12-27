import mongoose from 'mongoose';
import { LIMITS, PAYMENT_METHODS, SETTLEMENT_STATUSES } from '../../config/constants.js';

const settlementSchema = new mongoose.Schema(
  {
    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', required: true },
    from: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    to: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    amount: { type: Number, required: true, min: 1 },
    paymentMethod: { type: String, enum: PAYMENT_METHODS, required: true },
    reference: { type: String, default: null, maxlength: LIMITS.REASON_MAX_LENGTH },
    recordedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    clientId: { type: String, required: true },
    status: { type: String, enum: SETTLEMENT_STATUSES, required: true, default: 'recorded' },
    cancelledAt: { type: Date, default: null },
    cancelReason: { type: String, default: null, maxlength: LIMITS.REASON_MAX_LENGTH },
  },
  { timestamps: true, versionKey: false },
);

settlementSchema.index({ tripId: 1 });
// Double entry is prevented per recorder, exactly as it is for expenses.
settlementSchema.index({ recordedBy: 1, clientId: 1 }, { unique: true });

export const Settlement = mongoose.model('Settlement', settlementSchema);
