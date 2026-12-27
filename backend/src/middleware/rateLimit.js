import { ipKeyGenerator, rateLimit } from 'express-rate-limit';
import { ApiError } from '../shared/ApiError.js';
import { env } from '../config/env.js';

const MINUTE = 60_000;
const HOUR = 60 * MINUTE;

// In-memory store is fine for Phase 1 (single process). PLAN.md Step 9 moves
// these counters to Redis once the API runs as more than one copy.
const makeLimiter = ({
  windowMs,
  limit,
  keyGenerator,
  skipSuccessfulRequests = false,
  skipRequest = () => false,
}) =>
  rateLimit({
    windowMs,
    limit,
    standardHeaders: true,
    legacyHeaders: false,
    skipSuccessfulRequests,
    keyGenerator,
    skip: (req) => !env.RATE_LIMIT_ENABLED || skipRequest(req),
    handler: (_req, _res, next) => next(ApiError.rateLimited()),
  });

const ipKey = (req) => ipKeyGenerator(req.ip ?? '0.0.0.0');

/** Per user once `identify` has run, and per IP only for anonymous callers. */
export const userOrIpKey = (req) => req.user?.id ?? ipKey(req);

// Viewing a trip costs one request per thumbnail, which would eat the whole
// allowance on ordinary browsing. These are already gated by a signature that
// expires in ten minutes, so they are not counted.
const PHOTO_FILE = /^\/api\/v1\/attachments\/[0-9a-fA-F]{24}\/file$/;

export const isPhotoFileRequest = (req) => PHOTO_FILE.test(req.path);

export const globalLimiter = makeLimiter({
  windowMs: 15 * MINUTE,
  limit: 300,
  keyGenerator: userOrIpKey,
  skipRequest: isPhotoFileRequest,
});

/** Counts failed attempts only, keyed by account *and* IP. */
export const loginLimiter = makeLimiter({
  windowMs: 15 * MINUTE,
  limit: 10,
  skipSuccessfulRequests: true,
  keyGenerator: (req) =>
    `${String(req.body?.identifier ?? '')
      .trim()
      .toLowerCase()}:${ipKey(req)}`,
});

export const registerLimiter = makeLimiter({
  windowMs: HOUR,
  limit: 5,
  keyGenerator: ipKey,
});

/** Caps how much mail one address or one network can trigger. */
export const loginCodeRequestLimiter = makeLimiter({
  windowMs: HOUR,
  limit: 10,
  keyGenerator: (req) =>
    `${String(req.body?.identifier ?? '')
      .trim()
      .toLowerCase()}:${ipKey(req)}`,
});

/**
 * The second wall in front of a six-digit secret, after the per-code attempt
 * cap: even across fresh codes, guessing is bounded.
 */
export const loginCodeVerifyLimiter = makeLimiter({
  windowMs: 15 * MINUTE,
  limit: 10,
  skipSuccessfulRequests: true,
  keyGenerator: (req) =>
    `${String(req.body?.identifier ?? '')
      .trim()
      .toLowerCase()}:${ipKey(req)}`,
});

export const invitePreviewLimiter = makeLimiter({
  windowMs: 15 * MINUTE,
  limit: 30,
  keyGenerator: ipKey,
});

export const uploadLimiter = makeLimiter({
  windowMs: HOUR,
  limit: 60,
  keyGenerator: userOrIpKey,
});

export const geocodeLimiter = makeLimiter({
  windowMs: HOUR,
  limit: 30,
  keyGenerator: userOrIpKey,
});
