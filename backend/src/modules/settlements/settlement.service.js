import { ApiError } from '../../shared/ApiError.js';
import { withTransaction } from '../../shared/transaction.js';
import * as memberService from '../members/member.service.js';
import {
  settlementCancelledMessage,
  settlementRecordedMessage,
} from '../notifications/messages.js';
import * as notificationService from '../notifications/notification.service.js';
import * as tripService from '../trips/trip.service.js';
import * as userService from '../users/user.service.js';
import { Settlement } from './settlement.model.js';

/** API.md §3.6: the person paying, the person receiving, or an admin. */
const assertCanRecord = ({ from, to, userId, membership }) => {
  const involved = String(from) === String(userId) || String(to) === String(userId);
  if (!involved && membership.role !== 'admin') throw ApiError.forbidden();
};

export const record = async ({ trip, membership, userId, input }) => {
  if (String(input.from) === String(input.to)) {
    throw ApiError.validation('Check the highlighted fields.', {
      to: 'A repayment needs two different people.',
    });
  }

  assertCanRecord({ from: input.from, to: input.to, userId, membership });

  // Anyone who is or was a member: a member who leaves keeps their balance
  // (API.md §3.3) and the suggested plan still names them, so refusing to record
  // that repayment would leave a debt that can never be cleared.
  const members = await memberService.listMembers({ tripId: trip._id });
  const memberIds = new Set(members.map((member) => String(member.userId)));
  for (const field of ['from', 'to']) {
    if (!memberIds.has(String(input[field]))) {
      throw ApiError.validation('Check the highlighted fields.', {
        [field]: 'Must be someone in this trip.',
      });
    }
  }

  const actor = await userService.findById(userId);
  let pending = [];

  try {
    const settlement = await withTransaction(async (session) => {
      const [created] = await Settlement.create(
        [
          {
            tripId: trip._id,
            from: input.from,
            to: input.to,
            amount: input.amount,
            paymentMethod: input.paymentMethod,
            reference: input.reference ?? null,
            recordedBy: userId,
            clientId: input.clientId,
          },
        ],
        { session },
      );

      const message = settlementRecordedMessage({
        actorName: actor.name,
        amount: created.amount,
        currency: trip.currency,
      });

      // Both sides when an admin records for two other people: each of them is
      // "the other person" as far as the one recording it is concerned.
      pending = await notificationService.notify({
        entries: [created.from, created.to].map((recipient) => ({
          userId: recipient,
          type: 'settlement_recorded',
          data: { amount: created.amount, currency: trip.currency },
          message,
        })),
        actor: { id: userId, name: actor.name },
        trip,
        members,
        settlementId: created._id,
        session,
      });

      return created;
    });

    await notificationService.deliverAll(pending);
    return { settlement, isNew: true };
  } catch (error) {
    if (error?.code === 11000) {
      const existing = await Settlement.findOne({ recordedBy: userId, clientId: input.clientId });
      if (existing) return { settlement: existing, isNew: false };
    }
    throw error;
  }
};

export const listForTrip = ({ tripId }) =>
  Settlement.find({ tripId }).sort({ createdAt: -1, _id: -1 });

/** Cancelled repayments are excluded from every balance. */
export const listRecorded = ({ tripId }) => Settlement.find({ tripId, status: 'recorded' });

export const cancel = async ({ settlementId, userId, reason }) => {
  const settlement = await Settlement.findById(settlementId);
  if (!settlement) throw ApiError.notFound('Settlement');

  const membership = await memberService.assertActiveMembership({
    tripId: settlement.tripId,
    userId,
    what: 'Settlement',
  });

  // Addressed by the repayment's own id, so `tripAccess` never ran.
  const trip = await tripService.findById(settlement.tripId);
  tripService.assertNotArchived(trip);

  const recorded = String(settlement.recordedBy) === String(userId);
  if (!recorded && membership.role !== 'admin') throw ApiError.forbidden();

  if (settlement.status === 'cancelled') {
    throw ApiError.conflict('That repayment was already cancelled.');
  }

  const [actor, members] = await Promise.all([
    userService.findById(userId),
    memberService.listMembers({ tripId: settlement.tripId }),
  ]);
  let pending = [];

  await withTransaction(async (session) => {
    const cancelled = await Settlement.findOneAndUpdate(
      { _id: settlement._id, status: 'recorded' },
      { $set: { status: 'cancelled', cancelledAt: new Date(), cancelReason: reason } },
      { returnDocument: 'after', session },
    );
    if (!cancelled) throw ApiError.conflict('That repayment was already cancelled.');

    const message = settlementCancelledMessage({
      actorName: actor.name,
      amount: cancelled.amount,
      currency: trip.currency,
    });

    // The same two people as when it was recorded.
    pending = await notificationService.notify({
      entries: [cancelled.from, cancelled.to].map((recipient) => ({
        userId: recipient,
        type: 'settlement_cancelled',
        data: { amount: cancelled.amount, currency: trip.currency, reason },
        message,
      })),
      actor: { id: userId, name: actor.name },
      trip,
      members,
      settlementId: cancelled._id,
      session,
    });
  });

  await notificationService.deliverAll(pending);
};
