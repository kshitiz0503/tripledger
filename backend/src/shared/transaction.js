import mongoose from 'mongoose';

/**
 * All-or-nothing saves. Needs a replica set, which Atlas and
 * `mongodb-memory-server` (configured as a replica set) both provide.
 * Transient transaction errors are retried by the driver; a duplicate-key
 * error is not transient and propagates to the caller.
 */
export const withTransaction = (work) => mongoose.connection.transaction(work);
