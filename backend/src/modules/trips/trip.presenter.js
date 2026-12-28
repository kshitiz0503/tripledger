import { presentCover } from '../attachments/attachment.presenter.js';
import { presentMember } from '../members/member.presenter.js';
import { tripStatus } from './trip.service.js';

export const presentTripSummary = ({ trip, stats, cover = null }) => ({
  id: trip._id.toString(),
  name: trip.name,
  destination: trip.destination,
  startDate: trip.startDate,
  endDate: trip.endDate,
  status: tripStatus(trip),
  memberCount: stats.memberCount,
  expenseCount: stats.expenseCount,
  totalSpent: stats.totalSpent,
  cover: presentCover(cover),
});

export const presentTripDetail = ({
  trip,
  stats,
  members,
  myRole,
  myNet,
  latestExpenses,
  cover,
  muted,
}) => ({
  ...presentTripSummary({ trip, stats, cover }),
  currency: trip.currency,
  requirePayerConfirmation: trip.requirePayerConfirmation,
  myRole,
  myNet,
  // Whether the reader has muted this trip, so the app can show the toggle.
  muted,
  members: members.map(presentMember),
  latestExpenses,
});
