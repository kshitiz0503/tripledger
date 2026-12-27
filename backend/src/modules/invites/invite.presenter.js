import { env } from '../../config/env.js';
import { presentCover } from '../attachments/attachment.presenter.js';

const joinUrl = (code) => `https://${env.APP_DOMAIN}/join/${code}`;

/** The app draws its QR code from `url`. */
export const presentInvite = (invite) => ({
  id: invite._id.toString(),
  code: invite.code,
  url: joinUrl(invite.code),
  expiresAt: invite.expiresAt.toISOString(),
  uses: invite.uses,
  maxUses: invite.maxUses,
});

/**
 * Public preview: no expenses and no contact details, per API.md §3.3. The cover
 * is deliberately included, so whoever holds an invite link can see the photo
 * before joining.
 */
export const presentInvitePreview = ({ trip, invitedBy, memberCount, cover }) => ({
  tripName: trip.name,
  destination: trip.destination,
  startDate: trip.startDate,
  endDate: trip.endDate,
  invitedBy: invitedBy.name,
  memberCount,
  cover: presentCover(cover),
});
