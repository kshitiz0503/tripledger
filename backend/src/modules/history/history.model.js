import mongoose from 'mongoose';
import { HISTORY_ACTIONS, LIMITS } from '../../config/constants.js';

const changeSchema = new mongoose.Schema(
  {
    field: { type: String, required: true },
    from: { type: mongoose.Schema.Types.Mixed, default: null },
    to: { type: mongoose.Schema.Types.Mixed, default: null },
  },
  { _id: false },
);

/**
 * Append-only. Nothing in the codebase updates or deletes a history document,
 * which is what makes "who changed this expense, and why" answerable at all.
 */
const expenseHistorySchema = new mongoose.Schema(
  {
    expenseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Expense', required: true },
    actorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    action: { type: String, enum: HISTORY_ACTIONS, required: true },
    changes: { type: [changeSchema], default: [] },
    // `reason` is the machine-readable part — an edit's explanation or a
    // dispute's code — and `comment` is whatever the person typed. A dispute
    // carries both.
    reason: { type: String, default: null, maxlength: LIMITS.REASON_MAX_LENGTH },
    comment: { type: String, default: null, maxlength: LIMITS.REASON_MAX_LENGTH },
  },
  {
    timestamps: { createdAt: true, updatedAt: false },
    versionKey: false,
    collection: 'expenseHistory',
  },
);

expenseHistorySchema.index({ expenseId: 1, createdAt: -1 });

export const ExpenseHistory = mongoose.model('ExpenseHistory', expenseHistorySchema);
