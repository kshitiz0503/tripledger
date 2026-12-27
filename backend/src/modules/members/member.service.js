import mongoose from 'mongoose';
import { ApiError } from '../../shared/ApiError.js';
import { securityLogger } from '../../shared/logger.js';
import * as userService from '../users/user.service.js';
import { TripMember } from './member.model.js';

const ACTIVE = 'active';

export const addMember = async ({ tripId, userId, role = 'member', session }) => {
  try {
    const [member] = await TripMember.create([{ tripId, userId, role }], { session });
    return member;
  } catch (error) {
    if (error?.code === 11000) throw ApiError.conflict('That person is already in this trip.');
    throw error;
  }
};

export const findMembership = ({ tripId, userId }) => TripMember.findOne({ tripId, userId });

export const findActiveMembership = ({ tripId, userId }) =>
  TripMember.findOne({ tripId, userId, status: ACTIVE });

/**
 * The check behind every `/expenses/:id`, `/attachments/:id` and
 * `/settlements/:id` route: the document names its trip, and only then is
 * membership tested. A non-member gets 404, so the id tells them nothing.
 */
export const assertActiveMembership = async ({ tripId, userId, what }) => {
  const membership = await findActiveMembership({ tripId, userId });
  if (!membership) throw ApiError.notFound(what);
  return membership;
};

export const listMembers = ({ tripId, session } = {}) =>
  TripMember.find({ tripId })
    .sort({ joinedAt: 1, _id: 1 })
    .session(session ?? null);

export const listActiveMembers = ({ tripId, session } = {}) =>
  TripMember.find({ tripId, status: ACTIVE })
    .sort({ joinedAt: 1, _id: 1 })
    .session(session ?? null);

export const listMembershipsForUser = ({ userId }) =>
  TripMember.find({ userId, status: ACTIVE }).sort({ joinedAt: -1 });

/** `{ tripId: count }` for the trip list, in one query instead of one per trip. */
export const countActiveByTrip = async (tripIds) => {
  const rows = await TripMember.aggregate([
    { $match: { tripId: { $in: tripIds }, status: ACTIVE } },
    { $group: { _id: '$tripId', count: { $sum: 1 } } },
  ]);
  return new Map(rows.map((row) => [String(row._id), row.count]));
};

/**
 * Members plus their names, which every member-shaped response needs. Keeps the
 * users module behind its service instead of joining to its collection.
 */
export const listMembersWithUsers = async ({ tripId, session } = {}) => {
  const members = await listMembers({ tripId, session });
  if (members.length === 0) return [];

  const users = await userService.findManyByIds(members.map((member) => member.userId));
  const byId = new Map(users.map((user) => [String(user._id), user]));

  return members.map((member) => ({ member, user: byId.get(String(member.userId)) }));
};

const assertNotLastAdmin = async ({ tripId, member }) => {
  if (member.role !== 'admin' || member.status !== ACTIVE) return;
  const admins = await TripMember.countDocuments({ tripId, status: ACTIVE, role: 'admin' });
  if (admins > 1) return;
  throw ApiError.conflict('A trip needs at least one admin. Make someone else an admin first.');
};

export const changeRole = async ({ tripId, userId, role, actorId }) => {
  const member = await findActiveMembership({ tripId, userId });
  if (!member) throw ApiError.notFound('Member');

  if (member.role !== role) {
    if (role === 'member') await assertNotLastAdmin({ tripId, member });
    member.role = role;
    await member.save();
    securityLogger.warn({ tripId: String(tripId), actorId, role }, 'member role changed');
  }

  const user = await userService.findById(member.userId);
  return { member, user };
};

export const removeMember = async ({ tripId, userId, actorId, actorRole }) => {
  const removingSelf = String(userId) === String(actorId);
  if (!removingSelf && actorRole !== 'admin') throw ApiError.forbidden();

  const member = await findActiveMembership({ tripId, userId });
  if (!member) throw ApiError.notFound('Member');

  await assertNotLastAdmin({ tripId, member });

  // Soft: past expenses, shares and any unpaid balance stay in the trip.
  member.status = 'left';
  await member.save();
  securityLogger.warn({ tripId: String(tripId), actorId, removingSelf }, 'member removed');
};

/** Reactivates a former member rather than failing on the unique index. */
export const joinOrRejoin = async ({ tripId, userId, session }) => {
  const existing = await findMembership({ tripId, userId }).session(session ?? null);

  if (!existing) return addMember({ tripId, userId, session });

  if (existing.status === ACTIVE) throw ApiError.conflict('You are already in this trip.');

  existing.status = ACTIVE;
  existing.joinedAt = new Date();
  await existing.save({ session });
  return existing;
};

export const addFromContacts = async ({ tripId, actorId, userId }) => {
  // Endpoint 18 works only for someone the admin has already shared a trip with;
  // anyone else is unknown to them, so it is a 404 and not a 403.
  const contacts = await listContactUserIds({ userId: actorId });
  if (!contacts.includes(String(userId))) throw ApiError.notFound('User');

  const user = await userService.findById(userId);
  if (!user) throw ApiError.notFound('User');

  const member = await joinOrRejoin({ tripId, userId });
  return { member, user };
};

/** Endpoint 10. Lives here because it is derived entirely from membership. */
export const listContacts = async ({ userId, excludeTripId }) => {
  const ids = await listContactUserIds({ userId, excludeTripId });
  if (ids.length === 0) return [];

  const users = await userService.findManyByIds(ids);
  return users.sort((left, right) => left.name.localeCompare(right.name));
};

/**
 * Everyone the user has shared a trip with. `mongoose.trusted` opts these
 * operators out of `sanitizeFilter`; the ids come from our own collections.
 */
export const listContactUserIds = async ({ userId, excludeTripId }) => {
  const mine = await TripMember.find({ userId }).select('tripId');
  const tripIds = mine.map((member) => member.tripId);
  if (tripIds.length === 0) return [];

  const filter = {
    tripId: mongoose.trusted({ $in: tripIds }),
    userId: mongoose.trusted({ $ne: new mongoose.Types.ObjectId(String(userId)) }),
  };
  const others = await TripMember.find(filter).select('userId tripId');

  const excluded = new Set(
    excludeTripId
      ? others
          .filter((member) => String(member.tripId) === String(excludeTripId))
          .map((member) => String(member.userId))
      : [],
  );

  return [...new Set(others.map((member) => String(member.userId)))].filter(
    (id) => !excluded.has(id),
  );
};
