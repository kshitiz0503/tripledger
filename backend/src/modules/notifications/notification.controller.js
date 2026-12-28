import { respond } from '../../shared/respond.js';
import { presentNotification } from './notification.presenter.js';
import * as notificationService from './notification.service.js';

export const list = async (req, res) => {
  const { notifications, meta } = await notificationService.listForUser({
    userId: req.user.id,
    query: req.valid.query,
  });

  respond(res, 200, notifications.map(presentNotification), meta);
};

/** One number, without loading the list, for the badge on the app icon. */
export const unreadCount = async (req, res) => {
  respond(res, 200, { unreadCount: await notificationService.unreadCountFor(req.user.id) });
};

export const markRead = async (req, res) => {
  const { notification, unreadCount: remaining } = await notificationService.markRead({
    notificationId: req.valid.params.notificationId,
    userId: req.user.id,
  });

  respond(res, 200, { notification: presentNotification(notification), unreadCount: remaining });
};

export const markAllRead = async (req, res) => {
  const result = await notificationService.markAllRead({ userId: req.user.id });
  respond(res, 200, result);
};
