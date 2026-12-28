import mongoose from 'mongoose';
import { ApiError } from '../../shared/ApiError.js';
import { randomInviteCode } from '../../shared/crypto.js';
import { securityLogger } from '../../shared/logger.js';
import { withTransaction } from '../../shared/transaction.js';
import * as attachmentService from '../attachments/attachment.service.js';
import * as memberService from '../members/member.service.js';
import { memberJoinedMessage } from '../notifications/messages.js';
import * as notificationService from '../notifications/notification.service.js';
import * as tripService from '../trips/trip.service.js';
import * as userService from '../users/user.service.js';
import { Invite } from './invite.model.js';

const DAY_MS = 24 * 60 * 60 * 1000;
const CODE_ATTEMPTS = 5;

export const createInvite = async ({ tripId, createdBy, expiresInDays, maxUses }) => {
  const expiresAt = new Date(Date.now() + expiresInDays * DAY_MS);

  // The unique index decides whether a code is free; retrying on 11000 avoids a
  // check-then-insert race.
  for (let attempt = 1; ; attempt += 1) {
    try {
      return await Invite.create({
        tripId,
        code: randomInviteCode(),
        createdBy,
        expiresAt,
        maxUses,
      });
    } catch (error) {
      if (error?.code === 11000 && attempt < CODE_ATTEMPTS) continue;
      throw error;
    }
  }
};

export const listUsable = async (tripId) => {
  const invites = await Invite.find({
    tripId,
    revokedAt: null,
    expiresAt: mongoose.trusted({ $gt: new Date() }),
  }).sort({ createdAt: -1 });

  return invites.filter((invite) => invite.uses < invite.maxUses);
};

export const revoke = async ({ tripId, inviteId }) => {
  const invite = await Invite.findOne({ _id: inviteId, tripId });
  if (!invite) throw ApiError.notFound('Invite');

  if (!invite.revokedAt) {
    invite.revokedAt = new Date();
    await invite.save();
  }
};

const findUsableByCode = async (code, session) => {
  const invite = await Invite.findOne({ code }).session(session ?? null);
  if (!invite) throw ApiError.notFound('Invite');

  const unusable =
    invite.revokedAt !== null ||
    invite.expiresAt.getTime() <= Date.now() ||
    invite.uses >= invite.maxUses;
  if (unusable) throw ApiError.inviteExpired();

  return invite;
};

export const preview = async (code) => {
  const invite = await findUsableByCode(code);

  const trip = await tripService.findById(invite.tripId);
  if (!trip) throw ApiError.notFound('Invite');

  const invitedBy = await userService.findById(invite.createdBy);
  const counts = await memberService.countActiveByTrip([trip._id]);
  const [cover] = trip.coverAttachmentId
    ? await attachmentService.listByIds([trip.coverAttachmentId])
    : [];

  return {
    trip,
    invitedBy,
    memberCount: counts.get(String(trip._id)) ?? 0,
    cover: cover ?? null,
  };
};

export const accept = async ({ code, userId }) => {
  let pending = [];

  const joined = await withTransaction(async (session) => {
    const invite = await findUsableByCode(code, session);

    // Claim a use with the cap in the filter, so concurrent joins cannot both
    // take the last one.
    const claimed = await Invite.findOneAndUpdate(
      { _id: invite._id, uses: mongoose.trusted({ $lt: invite.maxUses }) },
      { $inc: { uses: 1 } },
      { returnDocument: 'after', session },
    );
    if (!claimed) throw ApiError.inviteExpired();

    const membership = await memberService.joinOrRejoin({
      tripId: invite.tripId,
      userId,
      session,
    });

    const trip = await tripService.findById(invite.tripId).session(session);

    // Event 10: the admins are told somebody joined.
    const [actor, members] = await Promise.all([
      userService.findById(userId),
      memberService.listMembers({ tripId: invite.tripId }),
    ]);

    pending = await notificationService.notify({
      entries: members
        .filter((member) => member.status === 'active' && member.role === 'admin')
        .map((admin) => ({
          userId: admin.userId,
          type: 'member_joined',
          message: memberJoinedMessage({ actorName: actor.name, tripName: trip.name }),
        })),
      actor: { id: userId, name: actor.name },
      trip,
      members,
      session,
    });

    securityLogger.warn({ tripId: String(invite.tripId), userId }, 'member joined by invite');

    return { trip, membership };
  });

  await notificationService.deliverAll(pending);
  return joined;
};
