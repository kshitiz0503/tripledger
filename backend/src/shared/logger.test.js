import { Writable } from 'node:stream';
import pino from 'pino';
import { describe, expect, it } from 'vitest';
import { REDACTED, scrub } from './logger.js';

/** Logs through a real pino instance wired the same way as the shared logger. */
const captureLogLine = (payload) => {
  let output = '';
  const sink = new Writable({
    write(chunk, _encoding, callback) {
      output += chunk.toString();
      callback();
    },
  });
  const log = pino(
    {
      base: null,
      timestamp: pino.stdTimeFunctions.isoTime,
      formatters: { level: (label) => ({ level: label }) },
      redact: { paths: ['req.headers.authorization'], censor: REDACTED },
      hooks: {
        logMethod(args, method) {
          return method.apply(this, [scrub(args[0]), ...args.slice(1)]);
        },
      },
    },
    sink,
  );
  log.info(payload, 'test');
  return output;
};

describe('logger redaction', () => {
  it('removes every value PLAN.md §5 forbids logging', () => {
    const line = captureLogLine({
      password: 'hunter2-plaintext',
      currentPassword: 'old-plaintext',
      passwordHash: '$argon2id$v=19$m=65536',
      accessToken: 'eyJhbGciOiJIUzI1NiJ9.secret',
      refreshToken: 'rt_abcdefghijklmnop',
      refreshTokenHash: 'deadbeefcafe',
      req: { headers: { authorization: 'Bearer leaked-token-value' } },
      body: { description: 'Dinner', amount: 50000 },
      code: 'k7Pq2xVb9T',
      inviteCode: 'z9Yx8Wv7Ut',
      signature: 'hmac-signature-value',
      signedUrl: 'https://api.test/attachments/1/file?signature=abc',
      storageKey: '2026-12-26/0f1e2d3c.jpg',
      latitude: 32.253,
      longitude: 77.178,
      email: 'kshitiz@example.com',
      phone: '+910000000000',
      identifier: 'kshitiz@example.com',
    });

    const forbidden = [
      'hunter2-plaintext',
      'old-plaintext',
      '$argon2id$v=19$m=65536',
      'eyJhbGciOiJIUzI1NiJ9.secret',
      'rt_abcdefghijklmnop',
      'deadbeefcafe',
      'Bearer leaked-token-value',
      'Dinner',
      'k7Pq2xVb9T',
      'z9Yx8Wv7Ut',
      'hmac-signature-value',
      '2026-12-26/0f1e2d3c.jpg',
      '32.253',
      '77.178',
      'kshitiz@example.com',
      '+910000000000',
    ];

    for (const value of forbidden) {
      expect(line, `"${value}" reached the log line`).not.toContain(value);
    }
    expect(line).toContain(REDACTED);
  });

  it('redacts emails and phone numbers that appear inside free text', () => {
    const line = captureLogLine({
      note: 'contact kshitiz@example.com or +91 90000 00000 about this',
    });
    expect(line).not.toContain('kshitiz@example.com');
    expect(line).not.toContain('+91 90000 00000');
    expect(line).toContain('[redacted-email]');
    expect(line).toContain('[redacted-phone]');
  });

  it('keeps the operational fields a request line needs', () => {
    const line = captureLogLine({
      requestId: 'b1f0c2a3',
      method: 'POST',
      route: '/api/v1/trips/:tripId/expenses',
      status: 201,
      durationMs: 84,
      userId: '665f00000000000000000001',
    });
    expect(line).toContain('b1f0c2a3');
    expect(line).toContain('/api/v1/trips/:tripId/expenses');
    expect(line).toContain('"status":201');
    expect(line).toContain('"durationMs":84');
    expect(line).toContain('665f00000000000000000001');
  });

  it('keeps error details usable while scrubbing their text', () => {
    const error = new Error('failed for kshitiz@example.com');
    const result = scrub({ err: error });
    expect(result.err.name).toBe('Error');
    expect(result.err.message).toBe('failed for [redacted-email]');
    expect(result.err.stack).toContain('logger.test.js');
  });

  it('logs ids and instants as the strings PLAN.md §5 shows', async () => {
    const mongoose = (await import('mongoose')).default;
    const id = new mongoose.Types.ObjectId('665f00000000000000000001');

    expect(scrub({ userId: id })).toEqual({ userId: '665f00000000000000000001' });
    expect(scrub({ at: new Date('2026-12-27T04:35:00.000Z') })).toEqual({
      at: '2026-12-27T04:35:00.000Z',
    });

    const line = captureLogLine({ userId: id, recordedAt: new Date('2026-12-27T04:35:00.000Z') });
    expect(line).toContain('"userId":"665f00000000000000000001"');
    expect(line).toContain('"recordedAt":"2026-12-27T04:35:00.000Z"');
  });

  it('survives circular structures', () => {
    const node = { name: 'a' };
    node.self = node;
    expect(scrub(node)).toEqual({ name: 'a', self: '[circular]' });
  });
});
