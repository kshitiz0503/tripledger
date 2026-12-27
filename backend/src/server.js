/**
 * Boots the API. Configuration is loaded dynamically so a missing or invalid
 * setting stops the process with a readable message instead of a stack trace.
 */
let env;
try {
  ({ env } = await import('./config/env.js'));
} catch (error) {
  console.error(error instanceof Error ? error.message : error);
  process.exit(1);
}

const { createApp } = await import('./app.js');
const { connectDatabase, disconnectDatabase } = await import('./config/database.js');
const { logger } = await import('./shared/logger.js');

await connectDatabase();

const server = createApp().listen(env.PORT, env.HOST, () => {
  logger.info({ port: env.PORT, host: env.HOST, env: env.NODE_ENV }, 'api listening');
});

let shuttingDown = false;

const shutdown = async (signal) => {
  if (shuttingDown) return;
  shuttingDown = true;
  logger.info({ signal }, 'shutting down');

  // Finish in-flight requests first, then close the database.
  await new Promise((resolve) => server.close(resolve));
  await disconnectDatabase();
  logger.info('shutdown complete');
  process.exit(0);
};

process.on('SIGTERM', () => void shutdown('SIGTERM'));
process.on('SIGINT', () => void shutdown('SIGINT'));
process.on('unhandledRejection', (reason) => {
  logger.error({ err: reason }, 'unhandled rejection');
});
