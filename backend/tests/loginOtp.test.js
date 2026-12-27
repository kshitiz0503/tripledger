import { describe, expect, it } from 'vitest';
import { LIMITS } from '../src/config/constants.js';
import { LoginCode } from '../src/modules/auth/loginCode.model.js';
import { api, DEFAULT_PASSWORD, registerUser } from './helpers/api.js';
import { codeFromLastEmail, lastMessage, outboxMessages } from './helpers/outbox.js';

const requestCode = (identifier) => api().post('/api/v1/auth/otp/request').send({ identifier });

const verifyCode = (identifier, code) =>
  api().post('/api/v1/auth/otp/verify').send({ identifier, code });

const accountWithCode = async (overrides = {}) => {
  const account = await registerUser({ email: 'otp@example.com', ...overrides });
  const asked = await requestCode(account.email);
  expect(asked.status).toBe(200);
  return { account, code: await codeFromLastEmail() };
};

describe('POST /auth/otp/request (endpoint 55)', () => {
  it('emails a six-digit code and says nothing else', async () => {
    const account = await registerUser({ name: 'Kshitiz', email: 'otp@example.com' });

    const response = await requestCode('otp@example.com');

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ success: true, data: { sent: true } });

    const message = await lastMessage();
    expect(message.headers.to).toBe('otp@example.com');
    expect(message.headers.subject).toMatch(/^\d{6} is your sign-in code$/);
    expect(message.plain).toContain('Hello Kshitiz,');
    expect(message.plain).toMatch(/\b\d{6}\b/);
    expect(message.html).toContain('<!doctype html>');
    expect(message.html).toMatch(/\b\d{6}\b/);
    expect(message.plain).toContain('expires in 10 minutes');

    // The answer itself never carries the code.
    expect(JSON.stringify(response.body)).not.toMatch(/\d{6}/);
    expect(account.id).toEqual(expect.any(String));
  });

  it('stores only a hash of the code', async () => {
    await registerUser({ email: 'otp@example.com' });
    await requestCode('otp@example.com');
    const code = await codeFromLastEmail();

    const record = await LoginCode.findOne({}).select('+codeHash');
    expect(record.codeHash).toMatch(/^\$argon2id\$/);
    expect(record.codeHash).not.toContain(code);
    expect(await LoginCode.findOne({})).toMatchObject({ attempts: 0, consumedAt: null });
  });

  it('answers the same for an address with no account, and sends nothing', async () => {
    const known = await registerUser({ email: 'otp@example.com' });
    const forKnown = await requestCode(known.email);
    const forStranger = await requestCode('nobody@example.com');

    expect(forStranger.status).toBe(forKnown.status);
    expect(JSON.stringify(forStranger.body)).toBe(JSON.stringify(forKnown.body));
    expect(await outboxMessages()).toHaveLength(1);
  });

  it('sends nothing for an account that has only a phone number', async () => {
    await registerUser({ phone: '+919000000123' });

    const response = await requestCode('+919000000123');

    expect(response.status).toBe(200);
    expect(await outboxMessages()).toHaveLength(0);
  });

  it('does not send a second code straight away', async () => {
    await registerUser({ email: 'otp@example.com' });

    await requestCode('otp@example.com');
    const again = await requestCode('otp@example.com');

    expect(again.status).toBe(200);
    expect(await outboxMessages()).toHaveLength(1);
    expect(await LoginCode.countDocuments({})).toBe(1);
  });

  it('replaces the old code when enough time has passed', async () => {
    await registerUser({ email: 'otp@example.com' });
    await requestCode('otp@example.com');
    const first = await codeFromLastEmail();

    await LoginCode.collection.updateMany(
      {},
      { $set: { createdAt: new Date(Date.now() - 5 * 60 * 1000) } },
    );
    await requestCode('otp@example.com');
    const second = await codeFromLastEmail();

    expect(await LoginCode.countDocuments({})).toBe(1);
    expect(second).not.toBe(first);
    // The first code is gone, so it cannot still be used.
    expect((await verifyCode('otp@example.com', first)).status).toBe(401);
  });

  it('refuses a body with unknown fields', async () => {
    const response = await api()
      .post('/api/v1/auth/otp/request')
      .send({ identifier: 'otp@example.com', password: 'sneaky' });

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toEqual({ password: 'Unexpected field.' });
  });

  it('needs an identifier', async () => {
    expect((await api().post('/api/v1/auth/otp/request').send({})).status).toBe(400);
  });
});

describe('POST /auth/otp/verify (endpoint 56)', () => {
  it('signs in and returns the same token pair as a password', async () => {
    const { account, code } = await accountWithCode({ name: 'Kshitiz' });

    const response = await verifyCode(account.email, code);

    expect(response.status).toBe(200);
    expect(response.body.data.user).toEqual({
      id: account.id,
      name: 'Kshitiz',
      email: 'otp@example.com',
    });
    expect(response.body.data.accessToken).toEqual(expect.any(String));
    expect(response.body.data.refreshToken).toEqual(expect.any(String));

    // The token works on a private route.
    const me = await api()
      .get('/api/v1/users/me')
      .set('Authorization', `Bearer ${response.body.data.accessToken}`);
    expect(me.status).toBe(200);
    expect(me.body.data.id).toBe(account.id);
  });

  it('works for an account identified by its phone number', async () => {
    await registerUser({ phone: '+919000000124', email: 'both@example.com' });
    await requestCode('+919000000124');
    const code = await codeFromLastEmail();

    const response = await verifyCode('+919000000124', code);
    expect(response.status).toBe(200);
  });

  it('spends the code, so it cannot be used twice', async () => {
    const { account, code } = await accountWithCode();

    expect((await verifyCode(account.email, code)).status).toBe(200);

    const again = await verifyCode(account.email, code);
    expect(again.status).toBe(401);
    expect(again.body.error.code).toBe('UNAUTHENTICATED');
  });

  it('lets only one of two simultaneous attempts in', async () => {
    const { account, code } = await accountWithCode();

    const results = await Promise.all([
      verifyCode(account.email, code),
      verifyCode(account.email, code),
    ]);

    expect(results.filter((result) => result.status === 200)).toHaveLength(1);
    expect(results.filter((result) => result.status === 401)).toHaveLength(1);
  });

  it('refuses a wrong code and counts the attempt', async () => {
    const { account, code } = await accountWithCode();
    const wrong = code === '000000' ? '111111' : '000000';

    const response = await verifyCode(account.email, wrong);

    expect(response.status).toBe(401);
    expect((await LoginCode.findOne({})).attempts).toBe(1);
    // The real code still works afterwards.
    expect((await verifyCode(account.email, code)).status).toBe(200);
  });

  it('throws the code away after too many wrong guesses', async () => {
    const { account, code } = await accountWithCode();
    const wrong = code === '000000' ? '111111' : '000000';

    for (let attempt = 0; attempt < LIMITS.LOGIN_CODE_MAX_ATTEMPTS; attempt += 1) {
      expect((await verifyCode(account.email, wrong)).status).toBe(401);
    }

    expect(await LoginCode.countDocuments({})).toBe(0);
    // Even the right code is useless now.
    expect((await verifyCode(account.email, code)).status).toBe(401);
  });

  it('refuses a code that has expired', async () => {
    const { account, code } = await accountWithCode();
    await LoginCode.collection.updateMany({}, { $set: { expiresAt: new Date(Date.now() - 1000) } });

    const response = await verifyCode(account.email, code);
    expect(response.status).toBe(401);
  });

  it('refuses another account’s code', async () => {
    const { code } = await accountWithCode();
    const other = await registerUser({ email: 'other@example.com' });

    const response = await verifyCode(other.email, code);
    expect(response.status).toBe(401);
  });

  it('answers an unknown account exactly as a wrong code', async () => {
    const { account, code } = await accountWithCode();
    const wrong = code === '000000' ? '111111' : '000000';

    const badCode = await verifyCode(account.email, wrong);
    const noAccount = await verifyCode('ghost@example.com', wrong);

    expect(badCode.status).toBe(401);
    expect(noAccount.status).toBe(401);
    expect(JSON.stringify(noAccount.body)).toBe(JSON.stringify(badCode.body));
  });

  it.each([
    ['too short', '12345'],
    ['too long', '1234567'],
    ['letters', 'abcdef'],
    ['empty', ''],
  ])('refuses a code that is %s', async (_label, code) => {
    const response = await verifyCode('otp@example.com', code);

    expect(response.status).toBe(400);
    expect(response.body.error.fields).toHaveProperty('code');
  });

  it('accepts a code with a leading zero', async () => {
    const account = await registerUser({ email: 'otp@example.com' });
    await requestCode(account.email);

    // Force a code that begins with a zero, hashed exactly as the service does.
    const { hashPassword } = await import('../src/modules/users/password.js');
    await LoginCode.collection.updateMany({}, { $set: { codeHash: await hashPassword('004213') } });

    expect((await verifyCode(account.email, '004213')).status).toBe(200);
  });
});

describe('password sign-in still works alongside codes', () => {
  it('accepts the password after a code has been requested', async () => {
    const account = await registerUser({ email: 'otp@example.com' });
    await requestCode(account.email);

    const response = await api()
      .post('/api/v1/auth/login')
      .send({ identifier: account.email, password: DEFAULT_PASSWORD });

    expect(response.status).toBe(200);
    expect(response.body.data.user.id).toBe(account.id);
  });

  it('accepts a code after a password sign-in', async () => {
    const account = await registerUser({ email: 'otp@example.com' });
    await api()
      .post('/api/v1/auth/login')
      .send({ identifier: account.email, password: DEFAULT_PASSWORD });

    await requestCode(account.email);
    const response = await verifyCode(account.email, await codeFromLastEmail());

    expect(response.status).toBe(200);
  });

  it('never accepts the password at the code endpoint', async () => {
    const account = await registerUser({ email: 'otp@example.com' });

    const response = await verifyCode(account.email, DEFAULT_PASSWORD);
    expect(response.status).toBe(400);
  });
});
