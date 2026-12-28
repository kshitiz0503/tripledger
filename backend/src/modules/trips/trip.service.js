import mongoose from 'mongoose';
import { ApiError } from '../../shared/ApiError.js';
import { withTransaction } from '../../shared/transaction.js';
import * as memberService from '../members/member.service.js';
import { tripArchivedMessage } from '../notifications/messages.js';
import * as notificationService from '../notifications/notification.service.js';
import * as userService from '../users/user.service.js';
import { Trip } from './trip.model.js';

const todayUtc = () => new Date().toISOString().slice(0, 10);

/** Worked out on read, never stored, so a trip ages without anything running. */
export const tripStatus = (trip) => {
  if (trip.archivedAt) return 'archived';
  return trip.endDate < todayUtc() ? 'past' : 'active';
};

export const findById = (tripId) => Trip.findById(tripId);

/**
 * An archived trip is a record, not a workspace: it can be read but nothing in
 * it may change. Every write path goes through this, including the two that are
 * addressed by their own id rather than the trip's.
 */
export const assertNotArchived = (trip) => {
  if (trip.archivedAt) {
    throw ApiError.conflict('This trip is archived. Nothing in it can be changed.');
  }
};

/** GET and HEAD are the only methods that read without changing anything. */
export const isReadRequest = (method) => method === 'GET' || method === 'HEAD';

export const createTrip = ({ ownerId, input }) =>
  withTransaction(async (session) => {
    const [trip] = await Trip.create([{ ...input, ownerId }], { session });
    const membership = await memberService.addMember({
      tripId: trip._id,
      userId: ownerId,
      role: 'admin',
      session,
    });
    return { trip, membership };
  });

export const listForUser = async ({ userId, status }) => {
  const memberships = await memberService.listMembershipsForUser({ userId });
  const tripIds = memberships.map((membership) => membership.tripId);
  if (tripIds.length === 0) return [];

  const trips = await Trip.find({ _id: mongoose.trusted({ $in: tripIds }) }).sort({
    startDate: -1,
    _id: -1,
  });

  const visible = status ? trips.filter((trip) => tripStatus(trip) === status) : trips;
  if (visible.length === 0) return [];

  const memberCounts = await memberService.countActiveByTrip(visible.map((trip) => trip._id));

  return visible.map((trip) => ({
    trip,
    memberCount: memberCounts.get(String(trip._id)) ?? 0,
  }));
};

export const update = async ({ trip, input, expenseCount }) => {
  // The cover goes through `applyTripCover`, which checks the photo and holds
  // the transaction. It must never reach the blind assign below.
  const { coverAttachmentId: _cover, ...fields } = input;

  const startDate = input.startDate ?? trip.startDate;
  const endDate = input.endDate ?? trip.endDate;
  if (endDate < startDate) {
    throw ApiError.validation('Check the highlighted fields.', {
      endDate: 'The end date must be on or after the start date.',
    });
  }

  if (input.currency && input.currency !== trip.currency && expenseCount > 0) {
    throw ApiError.validation('Check the highlighted fields.', {
      currency: 'The currency cannot change once the trip has expenses.',
    });
  }

  Object.assign(trip, fields);
  await trip.save();
  return trip;
};

/**
 * Written only by `attachmentService.applyTripCover`, inside its transaction, so
 * the pointer here and the photo's own `coverTripId` marker always agree.
 */
export const setCoverAttachment = async ({ trip, attachmentId, session }) => {
  trip.coverAttachmentId = attachmentId;
  await trip.save({ session });
  return trip;
};

/**
 * Event 14. `tripAccess` has already refused an archived trip, so this only ever
 * runs once, and every member is told.
 */
export const archive = async ({ trip, actorId }) => {
  const [actor, members] = await Promise.all([
    userService.findById(actorId),
    memberService.listMembers({ tripId: trip._id }),
  ]);
  let pending = [];

  await withTransaction(async (session) => {
    trip.archivedAt = new Date();
    await trip.save({ session });

    pending = await notificationService.notify({
      entries: members.map((member) => ({
        userId: member.userId,
        type: 'trip_archived',
        message: tripArchivedMessage({ actorName: actor.name, tripName: trip.name }),
      })),
      actor: { id: actorId, name: actor.name },
      trip,
      members,
      session,
    });
  });

  await notificationService.deliverAll(pending);
};
