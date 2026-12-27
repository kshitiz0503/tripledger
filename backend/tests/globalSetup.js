let replSet;

/**
 * One MongoDB for the whole run, always a replica set because every
 * `withTransaction` call fails without one. Workers are forked after this
 * returns, so they inherit MONGODB_URI; each picks its own database name.
 *
 * TEST_MONGODB_URI points the suite at an already-running replica set. Leaving
 * it unset is the default and keeps the tests free of any external dependency.
 */
export async function setup({ provide } = {}) {
  const uri = process.env.TEST_MONGODB_URI ?? (await startInMemoryReplicaSet());
  process.env.MONGODB_URI = uri;
  provide?.('mongoUri', uri);
}

const startInMemoryReplicaSet = async () => {
  const { MongoMemoryReplSet } = await import('mongodb-memory-server');
  replSet = await MongoMemoryReplSet.create({
    replSet: { count: 1, storageEngine: 'wiredTiger' },
  });
  return replSet.getUri();
};

export async function teardown() {
  await replSet?.stop();
}
