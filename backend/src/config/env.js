import { existsSync } from 'node:fs';
import path from 'node:path';
import { z } from 'zod';

// Load .env when present. In production the host supplies the values directly.
const envFile = path.resolve(process.cwd(), process.env.ENV_FILE ?? '.env');
if (existsSync(envFile)) process.loadEnvFile(envFile);

const bool = z
  .enum(['true', 'false'])
  .transform((value) => value === 'true')
  .or(z.boolean());

// Not `.strict()`: process.env legitimately carries hundreds of unrelated keys.
// Strictness belongs on request schemas, where unknown keys are an attack surface.
const schema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  HOST: z.string().min(1).default('0.0.0.0'),
  PORT: z.coerce.number().int().min(1).max(65535).default(5000),

  MONGODB_URI: z.string().min(1),
  MONGODB_DB_NAME: z.string().min(1).optional(),

  JWT_ACCESS_SECRET: z.string().min(32),
  ACCESS_TOKEN_TTL: z.string().min(2).default('15m'),
  REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().positive().default(30),

  SIGNED_URL_SECRET: z.string().min(32),
  SIGNED_URL_TTL_MINUTES: z.coerce.number().int().positive().default(10),

  API_BASE_URL: z.url(),
  APP_DOMAIN: z.string().min(1),
  CORS_ORIGINS: z.string().default(''),
  TRUST_PROXY: z.string().default('false'),

  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),

  RATE_LIMIT_ENABLED: bool.default(true),

  STORAGE_DRIVER: z.enum(['local']).default('local'),
  STORAGE_LOCAL_DIR: z.string().min(1).default('./uploads'),

  // Notifications are always saved for the app to read. A push driver only adds
  // a second delivery route on top; `none` is the Phase 1 default.
  PUSH_DRIVER: z.enum(['none']).default('none'),

  // `file` writes each message to EMAIL_OUTBOX_DIR and needs no credentials, so
  // development and tests work out of the box. `smtp` sends for real.
  EMAIL_DRIVER: z.enum(['file', 'smtp']).default('file'),
  EMAIL_FROM: z.string().min(3).default('Trip Expense Tracker <no-reply@localhost>'),
  EMAIL_OUTBOX_DIR: z.string().min(1).default('./tmp/outbox'),
  SMTP_HOST: z.string().min(1).optional(),
  SMTP_PORT: z.coerce.number().int().min(1).max(65535).default(587),
  SMTP_SECURE: bool.default(false),
  SMTP_USER: z.string().min(1).optional(),
  SMTP_PASSWORD: z.string().min(1).optional(),

  NOMINATIM_BASE_URL: z.url().default('https://nominatim.openstreetmap.org'),
  NOMINATIM_USER_AGENT: z.string().min(1),
  GEOCODE_TIMEOUT_MS: z.coerce.number().int().positive().default(3000),
});

const parsed = schema.safeParse(process.env);

if (!parsed.success) {
  const lines = parsed.error.issues.map((issue) => {
    const key = issue.path.map(String).join('.') || '(root)';
    const missing = process.env[key] === undefined || process.env[key] === '';
    return `  ${key}: ${missing ? 'is required but missing from the environment' : issue.message}`;
  });
  throw new Error(
    [
      'Cannot start: the environment is not configured correctly.',
      ...lines,
      `Checked ${envFile}${existsSync(envFile) ? '' : ' (file not found)'}. See .env.example.`,
    ].join('\n'),
  );
}

export const env = Object.freeze({
  ...parsed.data,
  corsOrigins: parsed.data.CORS_ORIGINS.split(',')
    .map((value) => value.trim())
    .filter(Boolean),
  isProduction: parsed.data.NODE_ENV === 'production',
  isTest: parsed.data.NODE_ENV === 'test',
});
