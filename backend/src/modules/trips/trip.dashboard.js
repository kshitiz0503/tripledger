import * as attachmentService from '../attachments/attachment.service.js';
import * as balanceService from '../balances/balance.service.js';
import { presentExpense } from '../expenses/expense.presenter.js';
import * as expenseService from '../expenses/expense.service.js';
import * as tripService from './trip.service.js';

/**
 * Composes endpoints 13 and 14 out of three modules. It lives outside
 * `trip.service` on purpose: the trip service must not depend on the expense
 * service, or the two would import each other. Nothing imports this file except
 * controllers, so the dependency graph stays one-way.
 */
const LATEST_EXPENSE_COUNT = 3;

const EMPTY_STATS = { expenseCount: 0, totalSpent: 0 };

/** One query for every cover on the page, never one query per trip. */
const coversFor = async (trips) => {
  const ids = trips.map((trip) => trip.coverAttachmentId).filter(Boolean);
  if (ids.length === 0) return new Map();

  const covers = await attachmentService.listByIds(ids);
  return new Map(covers.map((cover) => [String(cover._id), cover]));
};

export const listSummaries = async ({ userId, status }) => {
  const rows = await tripService.listForUser({ userId, status });
  if (rows.length === 0) return [];

  const trips = rows.map(({ trip }) => trip);
  const [stats, covers] = await Promise.all([
    expenseService.statsForTrips(trips.map((trip) => trip._id)),
    coversFor(trips),
  ]);

  return rows.map(({ trip, memberCount }) => ({
    trip,
    stats: { memberCount, ...(stats.get(String(trip._id)) ?? EMPTY_STATS) },
    cover: covers.get(String(trip.coverAttachmentId)) ?? null,
  }));
};

export const buildDetail = async ({ trip, membership }) => {
  // One balance pass already yields the members, the live expenses and the
  // total, so the dashboard needs nothing else but the latest few.
  const [balanceView, latest, covers] = await Promise.all([
    balanceService.forTrip({ trip }),
    expenseService.latestForTrip({ tripId: trip._id, limit: LATEST_EXPENSE_COUNT }),
    coversFor([trip]),
  ]);

  const { members, balances, expenses, totalSpent } = balanceView;
  const lookups = await expenseService.hydrate(latest);
  const mine = balances.find((row) => row.userId === String(membership.userId));

  return {
    trip,
    stats: {
      memberCount: members.filter(({ member }) => member.status === 'active').length,
      expenseCount: expenses.length,
      totalSpent,
    },
    members,
    myRole: membership.role,
    myNet: mine?.net ?? 0,
    muted: membership.muted === true,
    latestExpenses: latest.map((expense) => presentExpense(expense, lookups)),
    cover: covers.get(String(trip.coverAttachmentId)) ?? null,
  };
};
