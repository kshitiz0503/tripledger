import mongoose from 'mongoose';
import { env } from '../../config/env.js';
import { randomToken, sha256 } from '../../shared/crypto.js';
import { Session } from './session.model.js';

const DAY_MS = 24 * 60 * 60 * 1000;

const nextExpiry = () => new Date(Date.now() + env.REFRESH_TOKEN_TTL_DAYS * DAY_MS);

export const issueSession = async ({ userId, familyId = new mongoose.Types.ObjectId() }) => {
  const refreshToken = randomToken();
  await Session.create({
    userId,
    familyId,
    refreshTokenHash: sha256(refreshToken),
    expiresAt: nextExpiry(),
  });
  return { refreshToken, familyId };
};

/**
 * Atomic compare-and-set: only the first caller flips `usedAt`, so two
 * concurrent refreshes cannot both succeed and a token presented twice is
 * always reported as `replayed`.
 */
export const consumeRefreshToken = async (refreshToken) => {
  const refreshTokenHash = sha256(refreshToken);

  const consumed = await Session.findOneAndUpdate(
    { refreshTokenHash, usedAt: null },
    { $set: { usedAt: new Date() } },
    { returnDocument: 'after' },
  );
  if (consumed) return { outcome: 'consumed', session: consumed };

  const existing = await Session.findOne({ refreshTokenHash });
  if (!existing) return { outcome: 'unknown' };
  return { outcome: 'replayed', session: existing };
};

export const revokeFamily = (familyId) => Session.deleteMany({ familyId });

// `sanitizeFilter` wraps *every* operator object in `$eq`, ours included, so an
// intended operator must opt out. `keepFamilyId` comes from our own signed token.
export const revokeOtherFamilies = (userId, keepFamilyId) =>
  Session.deleteMany({ userId, familyId: mongoose.trusted({ $ne: keepFamilyId }) });

export const countSessions = (userId) => Session.countDocuments({ userId });
