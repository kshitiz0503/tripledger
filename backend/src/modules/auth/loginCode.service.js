import mongoose from 'mongoose';
import { LIMITS } from '../../config/constants.js';
import { randomNumericCode } from '../../shared/crypto.js';
import { securityLogger } from '../../shared/logger.js';
import { burnPasswordTime, hashPassword, verifyPassword } from '../users/password.js';
import { LoginCode } from './loginCode.model.js';

const MINUTE_MS = 60 * 1000;

const activeFor = (userId) =>
  LoginCode.findOne({
    userId,
    consumedAt: null,
    expiresAt: mongoose.trusted({ $gt: new Date() }),
  }).sort({ createdAt: -1 });

/**
 * Issues a fresh code, or declines when one was sent moments ago. Declining is
 * silent on purpose: the endpoint answers 200 either way, so a mailbox cannot be
 * flooded and no answer reveals whether the account exists.
 *
 * Any earlier code is destroyed first, so only the newest one can ever be used.
 */
export const issue = async ({ userId }) => {
  const existing = await activeFor(userId);
  if (existing) {
    const age = Date.now() - existing.createdAt.getTime();
    if (age < LIMITS.LOGIN_CODE_RESEND_SECONDS * 1000) {
      return { sent: false, expiresAt: existing.expiresAt };
    }
  }

  await LoginCode.deleteMany({ userId });

  const code = randomNumericCode();
  const expiresAt = new Date(Date.now() + LIMITS.LOGIN_CODE_TTL_MINUTES * MINUTE_MS);

  await LoginCode.create({ userId, codeHash: await hashPassword(code), expiresAt });

  return { sent: true, code, expiresAt };
};

/** Spends the same effort as `issue` so a missing account cannot be timed. */
export const burnIssueTime = () => burnPasswordTime(randomNumericCode());

/**
 * Checks a submitted code and spends it. A code works exactly once: the final
 * update is conditional on `consumedAt` still being null, so two requests
 * arriving together cannot both sign in.
 *
 * Wrong guesses are counted, and the code is destroyed once the allowance is
 * gone — that cap is what keeps a six-digit secret out of reach.
 */
export const consume = async ({ userId, code }) => {
  const record = await activeFor(userId).select('+codeHash');

  if (!record) {
    await burnPasswordTime(code);
    return false;
  }

  if (record.attempts >= LIMITS.LOGIN_CODE_MAX_ATTEMPTS) {
    await LoginCode.deleteOne({ _id: record._id });
    securityLogger.warn({ userId: record.userId }, 'sign-in code discarded: too many attempts');
    return false;
  }

  if (!(await verifyPassword(record.codeHash, code))) {
    const after = await LoginCode.findOneAndUpdate(
      { _id: record._id },
      { $inc: { attempts: 1 } },
      { returnDocument: 'after' },
    );

    if (after && after.attempts >= LIMITS.LOGIN_CODE_MAX_ATTEMPTS) {
      await LoginCode.deleteOne({ _id: record._id });
    }

    securityLogger.warn(
      { userId: record.userId, attempts: after?.attempts ?? record.attempts + 1 },
      'sign-in code refused',
    );
    return false;
  }

  const spent = await LoginCode.findOneAndUpdate(
    { _id: record._id, consumedAt: null },
    { $set: { consumedAt: new Date() } },
    { returnDocument: 'after' },
  );

  return Boolean(spent);
};

export const discardFor = (userId) => LoginCode.deleteMany({ userId });
