import mongoose from 'mongoose';
import { ApiError } from '../../shared/ApiError.js';
import { logger } from '../../shared/logger.js';
import { pageMeta, paginate } from '../../shared/paginate.js';
import { push } from '../../providers/push/index.js';
import { Notification } from './notification.model.js';

/**
 * Writes the notifications for one event, inside the caller's transaction, so a
 * change and the notifications about it are saved together or not at all.
 *
 * `members` is the trip's membership rows, passed in rather than looked up here.
 * That is what keeps this module a leaf: the member service raises events of its
 * own, so it has to be able to call this without the two importing each other.
 *
 * Four rules live here instead of at each of the twelve call sites:
 *
 *   1. the person who caused the event is never told about it;
 *   2. one person gets at most one notification per event, so the first entry
 *      listed for a recipient wins and any later one is dropped;
 *   3. only current members are written to, apart from ids in `alsoNotify`,
 *      which exists for the person who was just removed; and
 *   4. a member who muted the trip is skipped unless the entry is `urgent`.
 */
export const notify = async ({
  entries,
  actor,
  trip,
  members = [],
  expenseId = null,
  settlementId = null,
  alsoNotify = [],
  session,
}) => {
  const membership = new Map(members.map((member) => [String(member.userId), member]));
  const exempt = new Set(alsoNotify.map(String));
  const chosen = new Map();

  for (const entry of entries) {
    const userId = String(entry.userId);

    if (userId === String(actor.id)) continue;
    if (chosen.has(userId)) continue;

    const member = membership.get(userId);
    if (!exempt.has(userId) && member?.status !== 'active') continue;
    if (member?.muted && !entry.urgent) continue;

    chosen.set(userId, entry);
  }

  if (chosen.size === 0) return [];

  return Notification.create(
    [...chosen.values()].map((entry) => ({
      userId: entry.userId,
      type: entry.type,
      message: entry.message,
      data: entry.data ?? {},
      tripId: trip._id ?? trip.id,
      tripName: trip.name,
      actorId: actor.id,
      actorName: actor.name,
      expenseId,
      settlementId,
    })),
    // `ordered` is required by Mongoose whenever a session inserts more than one
    // document, and this inserts one per recipient.
    { session, ordered: true },
  );
};

export const unreadCountFor = (userId) => Notification.countDocuments({ userId, readAt: null });

/**
 * Hands the saved notifications to the push provider, with each recipient's new
 * unread total, so a driver can set the app icon badge without asking. Runs
 * after the transaction commits, never inside it, and a failure is logged
 * rather than thrown: the notification is already stored and endpoint 48 will
 * show it.
 */
export const deliverAll = async (notifications) => {
  if (!notifications || notifications.length === 0) return;

  try {
    const recipients = [...new Set(notifications.map((one) => String(one.userId)))];
    const unreadCounts = Object.fromEntries(
      await Promise.all(recipients.map(async (id) => [id, await unreadCountFor(id)])),
    );

    await push.deliver(notifications, { unreadCounts });
  } catch (error) {
    logger.warn({ err: error, count: notifications.length }, 'push delivery failed');
  }
};

export const listForUser = async ({ userId, query }) => {
  const { page, limit, skip } = paginate(query);
  const filter = { userId };
  if (query.unread) filter.readAt = null;

  const [notifications, total, unreadCount] = await Promise.all([
    Notification.find(filter).sort({ createdAt: -1, _id: -1 }).skip(skip).limit(limit),
    Notification.countDocuments(filter),
    Notification.countDocuments({ userId, readAt: null }),
  ]);

  return { notifications, meta: { ...pageMeta({ page, limit }, total), unreadCount } };
};

/** Scoped to the owner, so another person's id simply does not exist. */
export const markRead = async ({ notificationId, userId }) => {
  const notification =
    (await Notification.findOneAndUpdate(
      { _id: notificationId, userId, readAt: null },
      { $set: { readAt: new Date() } },
      { returnDocument: 'after' },
    )) ?? (await Notification.findOne({ _id: notificationId, userId }));

  if (!notification) throw ApiError.notFound('Notification');

  return { notification, unreadCount: await unreadCountFor(userId) };
};

export const markAllRead = async ({ userId }) => {
  const result = await Notification.updateMany(
    { userId, readAt: null },
    { $set: { readAt: new Date() } },
  );

  return { read: result.modifiedCount, unreadCount: await unreadCountFor(userId) };
};

export const countForUsers = (userIds) =>
  Notification.countDocuments({ userId: mongoose.trusted({ $in: userIds }) });
