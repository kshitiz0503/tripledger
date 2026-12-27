import pino from 'pino';
import { env } from '../config/env.js';

export const REDACTED = '[redacted]';
const MAX_DEPTH = 8;

/**
 * Keys whose values never reach a log line. Compared lowercase.
 * PLAN.md §5 "Never log": passwords, tokens, Authorization headers, request
 * bodies, reset or invite codes, signed photo links, exact GPS, emails, phones.
 */
const SENSITIVE_KEYS = new Set([
  'password',
  'newpassword',
  'currentpassword',
  'confirmpassword',
  'passwordhash',
  'token',
  'accesstoken',
  'refreshtoken',
  'refreshtokenhash',
  'resettoken',
  'jwt',
  'authorization',
  'cookie',
  'set-cookie',
  'proxy-authorization',
  'body',
  'payload',
  'code',
  'invitecode',
  'signature',
  'storagekey',
  'signedurl',
  'url',
  'latitude',
  'longitude',
  'lat',
  'lng',
  'lon',
  'email',
  'phone',
  'identifier',
  'secret',
  'apikey',
  'api_key',
]);

const EMAIL_PATTERN = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/g;
// Deliberately requires a leading `+` so ISO timestamps and ids are left intact.
const PHONE_PATTERN = /\+\d[\d\s().-]{7,}\d/g;

const scrubString = (value) =>
  value.replace(EMAIL_PATTERN, '[redacted-email]').replace(PHONE_PATTERN, '[redacted-phone]');

/**
 * Deep-redacts a value before it is handed to pino. Exported so the redaction
 * test can assert on it directly as well as through a real log line.
 */
export const scrub = (value, depth = 0, seen = new WeakSet()) => {
  if (typeof value === 'string') return scrubString(value);
  if (value === null || typeof value !== 'object') return value;
  if (depth >= MAX_DEPTH) return '[truncated]';
  if (seen.has(value)) return '[circular]';
  seen.add(value);

  if (value instanceof Error) {
    return {
      name: value.name,
      message: scrubString(value.message),
      stack: typeof value.stack === 'string' ? scrubString(value.stack) : undefined,
      status: value.status,
      errorCode: value.code,
    };
  }

  // Walking these as plain objects would log a Date as `{}` and an ObjectId as
  // its internal buffer fields, instead of the strings PLAN.md §5 shows.
  if (value instanceof Date) return value.toISOString();
  if (typeof value.toHexString === 'function') return value.toHexString();

  if (Array.isArray(value)) return value.map((item) => scrub(item, depth + 1, seen));

  const result = {};
  for (const [key, item] of Object.entries(value)) {
    result[key] = SENSITIVE_KEYS.has(key.toLowerCase()) ? REDACTED : scrub(item, depth + 1, seen);
  }
  return result;
};

export const logger = pino({
  level: env.LOG_LEVEL,
  base: null,
  timestamp: pino.stdTimeFunctions.isoTime,
  formatters: { level: (label) => ({ level: label }) },
  // Defence in depth: pino's own redaction runs after `scrub`.
  redact: {
    paths: ['req.headers.authorization', 'req.headers.cookie', 'req.body', 'res.headers'],
    censor: REDACTED,
  },
  hooks: {
    logMethod(args, method) {
      if (args.length > 0 && typeof args[0] === 'object' && args[0] !== null) {
        return method.apply(this, [scrub(args[0]), ...args.slice(1)]);
      }
      if (typeof args[0] === 'string') {
        return method.apply(this, [scrubString(args[0]), ...args.slice(1)]);
      }
      return method.apply(this, args);
    },
  },
});

/** PLAN.md §5: failed logins, reused refresh tokens, refused access, limits hit. */
export const securityLogger = logger.child({ type: 'security' });
