import { Router } from 'express';
import { attachmentRoutes } from './modules/attachments/attachment.routes.js';
import { authRoutes } from './modules/auth/auth.routes.js';
import { balanceRoutes } from './modules/balances/balance.routes.js';
import { expenseRoutes } from './modules/expenses/expense.routes.js';
import { geocodeRoutes } from './modules/geocode/geocode.routes.js';
import { healthRoutes } from './modules/health/health.routes.js';
import { historyRoutes } from './modules/history/history.routes.js';
import { inviteRoutes } from './modules/invites/invite.routes.js';
import { memberRoutes } from './modules/members/member.routes.js';
import { notificationRoutes } from './modules/notifications/notification.routes.js';
import { reportRoutes } from './modules/reports/report.routes.js';
import { settlementRoutes } from './modules/settlements/settlement.routes.js';
import { tripRoutes } from './modules/trips/trip.routes.js';
import { userRoutes } from './modules/users/user.routes.js';

/** Everything the API serves under /api/v1. */
export const apiRoutes = Router();

apiRoutes.use(healthRoutes);
apiRoutes.use(authRoutes);
apiRoutes.use(userRoutes);
apiRoutes.use(tripRoutes);
apiRoutes.use(memberRoutes);
apiRoutes.use(inviteRoutes);
apiRoutes.use(attachmentRoutes);
apiRoutes.use(expenseRoutes);
apiRoutes.use(historyRoutes);
apiRoutes.use(balanceRoutes);
apiRoutes.use(settlementRoutes);
apiRoutes.use(reportRoutes);
apiRoutes.use(notificationRoutes);
apiRoutes.use(geocodeRoutes);
