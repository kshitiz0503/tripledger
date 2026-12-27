import os from 'node:os';
import path from 'node:path';
import { rm } from 'node:fs/promises';
import mongoose from 'mongoose';
import { afterAll, beforeAll, beforeEach } from 'vitest';

const worker = process.env.VITEST_WORKER_ID ?? '1';
const uploadDir = path.join(os.tmpdir(), 'tept-test-uploads', worker);
const outboxDir = path.join(os.tmpdir(), 'tept-test-outbox', worker);

// Set before any src module reads process.env, and before .env could be found.
process.env.NODE_ENV = 'test';
process.env.ENV_FILE = '.env.nonexistent';
process.env.LOG_LEVEL ??= 'silent';
process.env.RATE_LIMIT_ENABLED ??= 'false';
process.env.JWT_ACCESS_SECRET ??= 'test-jwt-access-secret-0123456789abcdefgh';
process.env.SIGNED_URL_SECRET ??= 'test-signed-url-secret-0123456789abcdefgh';
process.env.API_BASE_URL ??= 'http://127.0.0.1:5000';
process.env.APP_DOMAIN ??= 'trips.test';
process.env.NOMINATIM_USER_AGENT ??= 'trip-expense-tracker-tests/1.0';
process.env.STORAGE_LOCAL_DIR = uploadDir;
// Mail goes to a throwaway directory, so the suite never needs a mail server.
process.env.EMAIL_DRIVER = 'file';
process.env.EMAIL_OUTBOX_DIR = outboxDir;
process.env.MONGODB_DB_NAME = `test_${worker}`;

beforeAll(async () => {
  // Importing the app registers every model through the route tree, so index
  // creation below covers all of them.
  await import('../src/app.js');
  const { connectDatabase, syncAllIndexes } = await import('../src/config/database.js');
  await connectDatabase();
  await syncAllIndexes();
});

beforeEach(async () => {
  await Promise.all([
    ...Object.values(mongoose.connection.collections).map((collection) =>
      collection.deleteMany({}),
    ),
    rm(outboxDir, { recursive: true, force: true }),
  ]);
});

afterAll(async () => {
  const { disconnectDatabase } = await import('../src/config/database.js');
  await disconnectDatabase();
  await rm(uploadDir, { recursive: true, force: true });
  await rm(outboxDir, { recursive: true, force: true });
});
