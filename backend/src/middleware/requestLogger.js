import pinoHttp from 'pino-http';
import { logger } from '../shared/logger.js';

/**
 * The matched route pattern, never the raw URL: raw URLs carry invite codes
 * and signed-link signatures, which PLAN.md §5 forbids logging.
 */
const routeOf = (req) => (req.route ? `${req.baseUrl ?? ''}${req.route.path}` : null);

// `quietResLogger` is load-bearing: without it pino-http ALSO bakes customProps
// into the child bindings at request start, so every line carries both the stale
// values (route unmatched, status 200) and the final ones as duplicate JSON keys.
// `quietReqLogger` is what puts the request id on the line at all.
// Exported so the log-shape test builds an identical instance over a capture stream.
export const requestLoggerOptions = {
  genReqId: (req) => req.id,
  quietReqLogger: true,
  quietResLogger: true,
  wrapSerializers: false,
  // undefined serializers flatten the line; raw URLs would leak invite codes.
  serializers: {
    req: () => undefined,
    res: () => undefined,
    err: () => undefined,
  },
  customAttributeKeys: { reqId: 'requestId', responseTime: 'durationMs' },
  customProps: (req, res) => ({
    method: req.method,
    route: routeOf(req),
    status: res.statusCode,
    userId: req.user?.id ?? null,
  }),
  customLogLevel: (_req, res, error) => (error || res.statusCode >= 500 ? 'error' : 'info'),
  customSuccessMessage: () => 'request',
  customErrorMessage: () => 'request',
};

export const requestLogger = pinoHttp({ ...requestLoggerOptions, logger });
