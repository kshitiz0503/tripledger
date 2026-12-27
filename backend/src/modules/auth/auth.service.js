import jwt from 'jsonwebtoken';
import { LIMITS } from '../../config/constants.js';
import { env } from '../../config/env.js';
import { email } from '../../providers/email/index.js';
import { loginCodeEmail } from '../../providers/email/templates.js';
import { ApiError } from '../../shared/ApiError.js';
import { securityLogger } from '../../shared/logger.js';
import { burnPasswordTime } from '../users/password.js';
import * as userService from '../users/user.service.js';
import * as loginCodeService from './loginCode.service.js';
import * as sessionService from './session.service.js';

/**
 * One message for "no such account" and one for "wrong password" would let
 * anyone enumerate accounts, so both paths raise this identical error.
 */
const signInRefused = () => ApiError.unauthenticated('Those sign-in details are not correct.');

const signAccessToken = (userId, familyId) =>
  jwt.sign({ sub: String(userId), sid: String(familyId) }, env.JWT_ACCESS_SECRET, {
    algorithm: 'HS256',
    expiresIn: env.ACCESS_TOKEN_TTL,
  });

const sessionResult = async (user) => {
  const { refreshToken, familyId } = await sessionService.issueSession({ userId: user._id });
  return { user, accessToken: signAccessToken(user._id, familyId), refreshToken };
};

export const register = async ({ name, email, phone, password }) => {
  const user = await userService.createUser({ name, email, phone, password });
  return sessionResult(user);
};

export const login = async ({ identifier, password }) => {
  const user = await userService.findByIdentifierWithHash(identifier);

  if (!user) {
    // Spend the same CPU a real verification would, so the two failures also
    // take the same amount of time.
    await burnPasswordTime(password);
    securityLogger.warn({ reason: 'unknown-account' }, 'sign-in refused');
    throw signInRefused();
  }

  if (!(await userService.checkPassword(user, password))) {
    securityLogger.warn({ userId: user._id, reason: 'wrong-password' }, 'sign-in refused');
    throw signInRefused();
  }

  return sessionResult(user);
};

/**
 * Sends a sign-in code to the address on the account. The answer is the same
 * whether or not the account exists, and whether or not a code was actually
 * sent, so this cannot be used to discover who has an account. An account with
 * no email simply receives nothing.
 */
export const requestLoginCode = async ({ identifier }) => {
  const user = await userService.findByIdentifier(identifier);

  if (!user?.email) {
    await loginCodeService.burnIssueTime();
    securityLogger.warn({ reason: 'no-deliverable-account' }, 'sign-in code not sent');
    return;
  }

  const issued = await loginCodeService.issue({ userId: user._id });
  if (!issued.sent) return;

  const message = loginCodeEmail({
    name: user.name,
    code: issued.code,
    expiresInMinutes: LIMITS.LOGIN_CODE_TTL_MINUTES,
  });

  await email.send({ to: user.email, ...message });
  securityLogger.warn({ userId: user._id }, 'sign-in code sent');
};

/** The second half of code sign-in: same session, same tokens as a password. */
export const loginWithCode = async ({ identifier, code }) => {
  const user = await userService.findByIdentifier(identifier);

  if (!user) {
    await burnPasswordTime(code);
    securityLogger.warn({ reason: 'unknown-account' }, 'code sign-in refused');
    throw signInRefused();
  }

  if (!(await loginCodeService.consume({ userId: user._id, code }))) {
    securityLogger.warn({ userId: user._id, reason: 'bad-code' }, 'code sign-in refused');
    throw signInRefused();
  }

  return sessionResult(user);
};

export const refresh = async ({ refreshToken }) => {
  const result = await sessionService.consumeRefreshToken(refreshToken);

  if (result.outcome === 'unknown') throw ApiError.unauthenticated('That session has ended.');

  if (result.outcome === 'replayed') {
    // A token that works twice means a copy is in someone else's hands, so the
    // whole login chain it belongs to is destroyed.
    await sessionService.revokeFamily(result.session.familyId);
    securityLogger.warn(
      { userId: result.session.userId, familyId: result.session.familyId },
      'refresh token replayed; session family revoked',
    );
    throw ApiError.unauthenticated('That session has ended.');
  }

  if (result.session.expiresAt.getTime() <= Date.now()) {
    await sessionService.revokeFamily(result.session.familyId);
    throw ApiError.unauthenticated('That session has ended.');
  }

  const user = await userService.findById(result.session.userId);
  if (!user) {
    await sessionService.revokeFamily(result.session.familyId);
    throw ApiError.unauthenticated('That session has ended.');
  }

  const rotated = await sessionService.issueSession({
    userId: user._id,
    familyId: result.session.familyId,
  });

  return {
    user,
    accessToken: signAccessToken(user._id, result.session.familyId),
    refreshToken: rotated.refreshToken,
  };
};

export const logout = async ({ refreshToken, userId }) => {
  const session = await sessionService.consumeRefreshToken(refreshToken);
  const familyId = session.session?.familyId;

  // Say nothing about whether the token existed or whose it was.
  if (familyId && String(session.session.userId) === String(userId)) {
    await sessionService.revokeFamily(familyId);
  }
};
