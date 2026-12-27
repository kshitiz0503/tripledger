import { mkdir, writeFile } from 'node:fs/promises';
import { randomBytes } from 'node:crypto';
import path from 'node:path';
import { env } from '../../config/env.js';
import { logger } from '../../shared/logger.js';

const outbox = () => path.resolve(process.cwd(), env.EMAIL_OUTBOX_DIR);

/**
 * A real `multipart/alternative` message, so the file opens in any mail client
 * exactly as the recipient would see it. Headers are folded the simple way and
 * the bodies go out as quoted-printable-free UTF-8 base64, which avoids having
 * to escape anything in the template.
 */
const compose = ({ from, to, subject, text, html }) => {
  const boundary = `----trip-expense-${randomBytes(12).toString('hex')}`;
  const encode = (body) => Buffer.from(body, 'utf8').toString('base64');

  return [
    `From: ${from}`,
    `To: ${to}`,
    `Subject: ${subject}`,
    `Date: ${new Date().toUTCString()}`,
    'MIME-Version: 1.0',
    `Content-Type: multipart/alternative; boundary="${boundary}"`,
    '',
    `--${boundary}`,
    'Content-Type: text/plain; charset=utf-8',
    'Content-Transfer-Encoding: base64',
    '',
    encode(text),
    '',
    `--${boundary}`,
    'Content-Type: text/html; charset=utf-8',
    'Content-Transfer-Encoding: base64',
    '',
    encode(html),
    '',
    `--${boundary}--`,
    '',
  ].join('\r\n');
};

/**
 * Writes the message to disk instead of sending it. This is the development and
 * test driver: it needs no credentials, and nothing about the message — least of
 * all a login code — reaches the logs.
 */
export const fileEmail = {
  driver: 'file',

  async send(message) {
    const directory = outbox();
    await mkdir(directory, { recursive: true });

    const name = `${Date.now()}-${randomBytes(6).toString('hex')}.eml`;
    const file = path.join(directory, name);
    await writeFile(file, compose({ from: env.EMAIL_FROM, ...message }));

    logger.info({ driver: 'file', file: name }, 'email written to the outbox');
    return { file };
  },
};
