import mongoose from 'mongoose';
import { ApiError } from '../../shared/ApiError.js';
import { securityLogger } from '../../shared/logger.js';
import { revokeOtherFamilies } from '../auth/session.service.js';
import { hashPassword, verifyPassword } from './password.js';
import { User } from './user.model.js';

const conflictFromDuplicateKey = (error) => {
  const field = Object.keys(error.keyPattern ?? {})[0];
  return ApiError.conflict(
    field === 'phone'
      ? 'That phone number is already registered.'
      : 'That email is already registered.',
  );
};

export const createUser = async ({ name, email, phone, password }) => {
  const passwordHash = await hashPassword(password);
  try {
    return await User.create({ name, email, phone, passwordHash });
  } catch (error) {
    if (error?.code === 11000) throw conflictFromDuplicateKey(error);
    throw error;
  }
};

export const findById = (id) => User.findById(id);

// `mongoose.trusted` opts this operator out of `sanitizeFilter`; see session.service.js.
export const findManyByIds = (ids) => User.find({ _id: mongoose.trusted({ $in: ids }) });

/** An email address or a phone number, exactly as login accepts them. */
export const findByIdentifier = (identifier) => {
  const value = identifier.trim();
  return User.findOne({ $or: [{ email: value.toLowerCase() }, { phone: value }] });
};

export const findByIdentifierWithHash = (identifier) =>
  findByIdentifier(identifier).select('+passwordHash');

export const checkPassword = (user, plain) => verifyPassword(user.passwordHash, plain);

export const updateProfile = async (id, { name, preferences }) => {
  const update = {};
  if (name !== undefined) update.name = name;
  for (const [key, value] of Object.entries(preferences ?? {})) {
    update[`preferences.${key}`] = value;
  }

  const user =
    Object.keys(update).length === 0
      ? await User.findById(id)
      : await User.findByIdAndUpdate(
          id,
          { $set: update },
          { returnDocument: 'after', runValidators: true },
        );

  if (!user) throw ApiError.notFound('User');
  return user;
};

export const changePassword = async ({ userId, keepFamilyId, currentPassword, newPassword }) => {
  const user = await User.findById(userId).select('+passwordHash');
  if (!user) throw ApiError.notFound('User');

  if (!(await verifyPassword(user.passwordHash, currentPassword))) {
    securityLogger.warn({ userId }, 'password change refused: wrong current password');
    throw ApiError.validation('Check the highlighted fields.', {
      currentPassword: 'Incorrect password.',
    });
  }

  user.passwordHash = await hashPassword(newPassword);
  await user.save();

  // PLAN.md §4: changing a password ends the user's *other* sessions.
  await revokeOtherFamilies(userId, keepFamilyId);
  securityLogger.warn({ userId }, 'password changed; other sessions ended');
};
