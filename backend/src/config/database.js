import mongoose from 'mongoose';
import { env } from './env.js';
import { logger } from '../shared/logger.js';

// Second layer behind strict Zod schemas: strips `$`-prefixed operators from filters.
mongoose.set('sanitizeFilter', true);
mongoose.set('strictQuery', true);

export const connectDatabase = async (uri = env.MONGODB_URI) => {
  await mongoose.connect(uri, {
    dbName: env.MONGODB_DB_NAME,
    serverSelectionTimeoutMS: 10_000,
  });
  logger.info({ database: databaseStatus() }, 'database connected');
  return mongoose.connection;
};

export const disconnectDatabase = async () => {
  await mongoose.disconnect();
};

const READY_STATES = {
  0: 'disconnected',
  1: 'connected',
  2: 'connecting',
  3: 'disconnecting',
};

export const databaseStatus = () => READY_STATES[mongoose.connection.readyState] ?? 'unknown';

export const syncAllIndexes = async () => {
  await Promise.all(Object.values(mongoose.models).map((model) => model.syncIndexes()));
};
