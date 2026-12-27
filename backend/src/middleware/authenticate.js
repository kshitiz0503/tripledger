import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { ApiError } from '../shared/ApiError.js';

/**
 * Returns the caller the token names, or null. Pinning the algorithm stops a
 * token signed with `alg: none`, or with the public half of an asymmetric key,
 * from being accepted.
 */
const userFromToken = (req) => {
  const [scheme, token] = (req.headers.authorization ?? '').split(' ');
  if (scheme !== 'Bearer' || !token) return null;

  try {
    const payload = jwt.verify(token, env.JWT_ACCESS_SECRET, { algorithms: ['HS256'] });
    if (!payload?.sub || !payload?.sid) return null;
    return { id: String(payload.sub), sessionFamilyId: String(payload.sid) };
  } catch {
    return null;
  }
};

/**
 * Sets `req.user` when a valid token is present and never refuses a request.
 * It runs before the request limiter so the limiter can count per user instead
 * of lumping everyone behind one hotel's Wi-Fi together (PLAN.md §4). It grants
 * nothing: `authenticate` is still the only gate on a private route.
 */
export const identify = (req, _res, next) => {
  req.user = userFromToken(req) ?? undefined;
  next();
};

/**
 * Sets `req.user` from the access token and nothing else. Every `addedBy` and
 * acting-user value in the codebase reads from here, never from a request body.
 */
export const authenticate = (req, _res, next) => {
  // `identify` already verified the signature when it found a user.
  req.user = req.user ?? userFromToken(req);
  if (!req.user) throw ApiError.unauthenticated();
  next();
};
