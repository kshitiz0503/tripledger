/**
 * Deletes uploads that nothing is using, and their stored files, after the
 * window in API.md §3.4. Phase 1 has no job runner, so this is meant to be run
 * daily from cron; PLAN.md Step 9 moves it into BullMQ.
 *
 * The rule itself lives in `attachmentService.removeOrphans`, so it can be
 * tested without starting a process.
 */
import { LIMITS } from '../src/config/constants.js';
import { connectDatabase, disconnectDatabase } from '../src/config/database.js';
import * as attachmentService from '../src/modules/attachments/attachment.service.js';
import { logger } from '../src/shared/logger.js';

const DAY_MS = 24 * 60 * 60 * 1000;

const run = async () => {
  await connectDatabase();

  const olderThan = new Date(Date.now() - LIMITS.ATTACHMENT_ORPHAN_DAYS * DAY_MS);
  const removed = await attachmentService.removeOrphans({ olderThan });

  logger.info({ removed, olderThan: olderThan.toISOString() }, 'orphan uploads cleaned up');
  console.log(
    `Removed ${removed} unused upload(s) last touched before ${olderThan.toISOString()}.`,
  );

  await disconnectDatabase();
};

try {
  await run();
} catch (error) {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
  await disconnectDatabase();
}
