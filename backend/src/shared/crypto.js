import { createHash, createHmac, randomBytes, randomInt, timingSafeEqual } from 'node:crypto';
import { env } from '../config/env.js';
import { API_PREFIX, LIMITS } from '../config/constants.js';

// Ambiguous glyphs (0/O, 1/I/l) removed so codes survive being read aloud.
const CODE_ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

export const randomInviteCode = (length = LIMITS.INVITE_CODE_LENGTH) => {
  let code = '';
  for (let index = 0; index < length; index += 1) {
    code += CODE_ALPHABET[randomInt(0, CODE_ALPHABET.length)];
  }
  return code;
};

/**
 * A sign-in code, as digits only so it can be read aloud and typed on a number
 * pad. Zero-padded, because "042137" is as valid as any other draw and trimming
 * the leading zero would shrink the keyspace.
 */
export const randomNumericCode = (digits = LIMITS.LOGIN_CODE_DIGITS) => {
  const ceiling = 10 ** digits;
  return String(randomInt(0, ceiling)).padStart(digits, '0');
};

/** Refresh tokens are opaque random values; only their hash is stored. */
export const randomToken = () => randomBytes(48).toString('base64url');

export const sha256 = (value) => createHash('sha256').update(value).digest('hex');

/** Never derived from the name the user sent. */
export const randomStorageKey = (extension) =>
  `${new Date().toISOString().slice(0, 10)}/${randomBytes(16).toString('hex')}.${extension}`;

const accessSignature = (attachmentId, expiresAtMs) =>
  createHmac('sha256', env.SIGNED_URL_SECRET)
    .update(`${attachmentId}.${expiresAtMs}`)
    .digest('base64url');

export const signAttachmentAccess = (attachmentId, expiresAtMs) => ({
  signature: accessSignature(attachmentId, expiresAtMs),
  expires: String(expiresAtMs),
});

/**
 * The one place a photo link is built. Endpoint 27 and every `cover` field use
 * it, so a link's shape and lifetime are defined once.
 */
export const signedAttachmentUrl = (attachmentId) => {
  const expiresAt = new Date(Date.now() + env.SIGNED_URL_TTL_MINUTES * 60 * 1000);
  const { signature, expires } = signAttachmentAccess(attachmentId, expiresAt.getTime());

  return {
    url: `${env.API_BASE_URL}${API_PREFIX}/attachments/${attachmentId}/file?expires=${expires}&signature=${signature}`,
    expiresAt,
  };
};

export const verifyAttachmentAccess = (attachmentId, expires, signature) => {
  const expiresAtMs = Number(expires);
  if (!Number.isSafeInteger(expiresAtMs) || expiresAtMs <= Date.now()) return false;
  const expected = Buffer.from(accessSignature(attachmentId, expiresAtMs));
  const received = Buffer.from(String(signature ?? ''));
  if (expected.length !== received.length) return false;
  return timingSafeEqual(expected, received);
};
