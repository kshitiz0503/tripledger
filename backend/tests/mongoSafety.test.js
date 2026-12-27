import mongoose from 'mongoose';
import { beforeEach, describe, expect, it } from 'vitest';

/**
 * `sanitizeFilter` is on globally (PLAN.md §4). It wraps every filter *value*
 * that is an operator object in `$eq` — including operators the application
 * itself writes, which is why those must be marked `mongoose.trusted()`.
 * These tests pin both halves of that contract, because the protection is only
 * real while the global setting stays on.
 */
const Probe = mongoose.model(
  'MongoSafetyProbe',
  new mongoose.Schema(
    { n: Number, s: String, any: mongoose.Schema.Types.Mixed },
    { versionKey: false },
  ),
);

const injected = () => JSON.parse('{"$gt": ""}');

describe('mongoose sanitizeFilter', () => {
  // Inside the suite, so it runs after the global per-test collection wipe.
  beforeEach(async () => {
    await Probe.create([
      { n: 1, s: 'a', any: 'a' },
      { n: 2, s: 'b', any: 'b' },
      { n: 3, s: 'c', any: 'c' },
    ]);
  });

  it('runs operators the application marks as trusted', async () => {
    const found = async (filter) => (await Probe.find(filter)).map((doc) => doc.n).sort();

    expect(await found({ n: mongoose.trusted({ $ne: 2 }) })).toEqual([1, 3]);
    expect(await found({ n: mongoose.trusted({ $gte: 2 }) })).toEqual([2, 3]);
    expect(await found({ s: mongoose.trusted({ $in: ['a', 'c'] }) })).toEqual([1, 3]);
    expect(await found({ s: mongoose.trusted({ $regex: 'a' }) })).toEqual([1]);
    expect(await Probe.countDocuments({ s: mongoose.trusted({ $exists: true }) })).toBe(3);
    expect(await found({ $or: [{ n: 1 }, { s: 'c' }] })).toEqual([1, 3]);
  });

  it('neutralises an operator object arriving as a value', async () => {
    // On an untyped path the injected operator becomes a literal `$eq` and
    // matches nothing. What must never happen is matching all three documents.
    expect(await Probe.find({ any: injected() })).toHaveLength(0);
    expect(await Probe.countDocuments({ any: injected() })).toBe(0);
  });

  it('refuses an operator object arriving as a value on a typed path', async () => {
    // Wrapped in `$eq`, `{ $gt: '' }` is then cast to the path's type and fails.
    // `errorHandler` turns that CastError into a 400, never a widened result.
    await expect(Probe.find({ s: injected() })).rejects.toMatchObject({ name: 'CastError' });
  });

  it('leaves an untrusted operator written by hand wrapped, proving the setting is on', async () => {
    await expect(Probe.find({ n: { $ne: 2 } })).rejects.toMatchObject({ name: 'CastError' });
  });
});
