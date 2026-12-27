import { Writable } from 'node:stream';
import express from 'express';
import pino from 'pino';
import pinoHttp from 'pino-http';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { requestId } from '../src/middleware/requestId.js';
import { requestLoggerOptions } from '../src/middleware/requestLogger.js';

const app = createApp();

describe('GET /api/v1/health (endpoint 53)', () => {
  it('reports the database status', async () => {
    const response = await request(app).get('/api/v1/health');

    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      success: true,
      data: {
        status: 'ok',
        database: 'connected',
        uptimeSeconds: expect.any(Number),
      },
    });
  });

  it('needs no token', async () => {
    const response = await request(app).get('/api/v1/health');
    expect(response.status).toBe(200);
  });
});

describe('cross-cutting response contract', () => {
  it('answers an unknown URL with the standard error envelope', async () => {
    const response = await request(app).get('/api/v1/does-not-exist');

    expect(response.status).toBe(404);
    expect(response.body).toEqual({
      success: false,
      error: { code: 'NOT_FOUND', message: 'Route not found.' },
    });
  });

  it('answers an unknown URL outside the base path the same way', async () => {
    const response = await request(app).get('/nope/deeper');
    expect(response.status).toBe(404);
    expect(response.body.error.code).toBe('NOT_FOUND');
  });

  it('puts X-Request-Id on success and on error responses', async () => {
    const ok = await request(app).get('/api/v1/health');
    const missing = await request(app).get('/api/v1/nope');

    expect(ok.headers['x-request-id']).toMatch(/^[0-9a-f]{16}$/);
    expect(missing.headers['x-request-id']).toMatch(/^[0-9a-f]{16}$/);
    expect(ok.headers['x-request-id']).not.toBe(missing.headers['x-request-id']);
  });

  it('refuses a JSON body over 100 KB', async () => {
    const response = await request(app)
      .post('/api/v1/auth/login')
      .set('Content-Type', 'application/json')
      .send(JSON.stringify({ identifier: 'x'.repeat(120 * 1024) }));

    expect(response.status).toBe(413);
    expect(response.body.error.code).toBe('FILE_TOO_LARGE');
  });

  it('refuses a malformed JSON body', async () => {
    const response = await request(app)
      .post('/api/v1/auth/login')
      .set('Content-Type', 'application/json')
      .send('{"identifier": ');

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
  });

  it('sends helmet security headers', async () => {
    const response = await request(app).get('/api/v1/health');
    expect(response.headers['x-content-type-options']).toBe('nosniff');
    expect(response.headers['x-powered-by']).toBeUndefined();
  });
});

describe('request log line (PLAN.md §5)', () => {
  const capture = async (path) => {
    const lines = [];
    const sink = new Writable({
      write(chunk, _encoding, callback) {
        lines.push(chunk.toString());
        callback();
      },
    });
    const probe = express();
    probe.use(requestId);
    probe.use(pinoHttp({ ...requestLoggerOptions, logger: pino({ base: null }, sink) }));
    probe.get('/trips/:tripId/expenses', (_req, res) => res.status(201).json({ ok: true }));

    const response = await request(probe).get(path);
    await new Promise((resolve) => setImmediate(resolve));
    return { response, lines };
  };

  it('logs one line carrying the id that went back in X-Request-Id', async () => {
    const { response, lines } = await capture('/trips/abc/expenses');

    expect(lines).toHaveLength(1);
    expect(JSON.parse(lines[0])).toMatchObject({
      requestId: response.headers['x-request-id'],
      method: 'GET',
      route: '/trips/:tripId/expenses',
      status: 201,
      userId: null,
      durationMs: expect.any(Number),
    });
  });

  it('writes each field exactly once', async () => {
    const { lines } = await capture('/trips/abc/expenses');

    for (const field of ['requestId', 'method', 'route', 'status', 'durationMs', 'userId']) {
      expect(lines[0].match(new RegExp(`"${field}":`, 'g'))).toHaveLength(1);
    }
  });

  it('logs the route pattern, never the raw URL', async () => {
    const { lines } = await capture('/trips/k7Pq2xVb9T/expenses');
    expect(lines[0]).not.toContain('k7Pq2xVb9T');
  });
});
