import cors from 'cors';
import express from 'express';
import helmet from 'helmet';
import { env } from './config/env.js';
import { API_PREFIX, LIMITS } from './config/constants.js';
import { identify } from './middleware/authenticate.js';
import { errorHandler, notFoundHandler } from './middleware/errorHandler.js';
import { globalLimiter } from './middleware/rateLimit.js';
import { requestId } from './middleware/requestId.js';
import { requestLogger } from './middleware/requestLogger.js';
import { apiRoutes } from './routes.js';

const trustProxySetting = () => {
  if (env.TRUST_PROXY === 'false') return false;
  if (env.TRUST_PROXY === 'true') return true;
  const asNumber = Number(env.TRUST_PROXY);
  return Number.isInteger(asNumber) ? asNumber : env.TRUST_PROXY;
};

/** Builds the app without listening, so tests can drive it directly. */
export const createApp = () => {
  const app = express();

  // Must match the hosting, or per-IP request limits count the proxy instead.
  app.set('trust proxy', trustProxySetting());
  app.set('query parser', 'simple');
  app.disable('x-powered-by');

  app.use(requestId);
  app.use(requestLogger);
  app.use(helmet());
  // Mobile apps do not send Origin, so CORS is not an authentication check.
  app.use(cors({ origin: env.corsOrigins.length > 0 ? env.corsOrigins : false }));
  app.use(express.json({ limit: LIMITS.JSON_BODY_BYTES }));
  // Before the limiter, so it counts per user and not per shared IP.
  app.use(identify);
  app.use(globalLimiter);

  app.use(API_PREFIX, apiRoutes);

  // Express 5 requires a named wildcard; bare '*' throws at startup.
  app.use('/*splat', notFoundHandler);
  app.use(errorHandler);

  return app;
};
