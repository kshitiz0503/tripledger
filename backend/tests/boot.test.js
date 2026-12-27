import { execFile } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { promisify } from 'node:util';
import { describe, expect, it } from 'vitest';

const run = promisify(execFile);
const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/** A fully valid environment; individual tests remove one key from it. */
const validEnv = () => ({
  PATH: process.env.PATH,
  NODE_ENV: 'test',
  ENV_FILE: '.env.nonexistent',
  LOG_LEVEL: 'silent',
  MONGODB_URI: 'mongodb://127.0.0.1:27017',
  JWT_ACCESS_SECRET: 'boot-test-access-secret-0123456789abcdef',
  SIGNED_URL_SECRET: 'boot-test-signed-url-secret-0123456789ab',
  API_BASE_URL: 'http://127.0.0.1:5000',
  APP_DOMAIN: 'trips.test',
  NOMINATIM_USER_AGENT: 'trip-expense-tracker-tests/1.0',
});

const loadEnvModule = (env) =>
  run(
    process.execPath,
    [
      '--input-type=module',
      '-e',
      "import('./src/config/env.js').then(() => console.log('LOADED')).catch((error) => { console.error(error.message); process.exit(1); });",
    ],
    { cwd: projectRoot, env },
  );

describe('configuration check', () => {
  it('boots when every required setting is present', async () => {
    const { stdout } = await loadEnvModule(validEnv());
    expect(stdout).toContain('LOADED');
  });

  it.each(['MONGODB_URI', 'JWT_ACCESS_SECRET', 'SIGNED_URL_SECRET', 'APP_DOMAIN', 'API_BASE_URL'])(
    'stops with a message naming %s when it is missing',
    async (key) => {
      const env = validEnv();
      delete env[key];

      const failure = await loadEnvModule(env).catch((error) => error);

      expect(failure.code).toBe(1);
      expect(failure.stderr).toContain(key);
      expect(failure.stderr).toContain('is required but missing from the environment');
      expect(failure.stderr).toContain('Cannot start');
    },
  );

  it('explains a setting that is present but invalid', async () => {
    const env = { ...validEnv(), JWT_ACCESS_SECRET: 'too-short' };

    const failure = await loadEnvModule(env).catch((error) => error);

    expect(failure.code).toBe(1);
    expect(failure.stderr).toContain('JWT_ACCESS_SECRET');
    expect(failure.stderr).not.toContain('is required but missing');
  });
});
