import argon2 from 'argon2';

const OPTIONS = { type: argon2.argon2id };

export const hashPassword = (plain) => argon2.hash(plain, OPTIONS);

export const verifyPassword = async (hash, plain) => {
  try {
    return await argon2.verify(hash, plain);
  } catch {
    return false;
  }
};

/**
 * Burns the same amount of CPU as a real verification so "no such account" and
 * "wrong password" cannot be told apart by how long the answer takes.
 */
export const burnPasswordTime = async (plain) => {
  await argon2.hash(plain, OPTIONS);
};
