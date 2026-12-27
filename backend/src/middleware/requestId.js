import { randomBytes } from 'node:crypto';

/**
 * Always server-generated: an inbound X-Request-Id would let a caller poison
 * the log stream. The same id goes back on every response, success or error.
 */
export const requestId = (req, res, next) => {
  req.id = randomBytes(8).toString('hex');
  res.setHeader('X-Request-Id', req.id);
  next();
};
