import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';

const directory = () => path.resolve(process.cwd(), process.env.EMAIL_OUTBOX_DIR);

/**
 * Reads what the `file` email driver actually wrote. Going through the real
 * message, rather than reaching into the database, is what proves the address,
 * the subject and both bodies are right.
 */
const parse = (raw) => {
  const [head, ...rest] = raw.split('\r\n\r\n');
  const headers = Object.fromEntries(
    head
      .split('\r\n')
      .map((line) => line.split(/:\s(.+)/))
      .filter((pair) => pair.length > 1)
      .map(([key, value]) => [key.toLowerCase(), value]),
  );

  const body = rest.join('\r\n\r\n');
  const boundary = /boundary="([^"]+)"/.exec(headers['content-type'])?.[1];

  const parts = body
    .split(`--${boundary}`)
    .filter((part) => part.includes('Content-Type: text/'))
    .map((part) => {
      const [partHead, ...partBody] = part.trimStart().split('\r\n\r\n');
      const type = /Content-Type:\s*text\/(\w+)/.exec(partHead)?.[1];
      return [type, Buffer.from(partBody.join('\r\n\r\n').trim(), 'base64').toString('utf8')];
    });

  return { headers, ...Object.fromEntries(parts) };
};

export const outboxMessages = async () => {
  let names;
  try {
    names = (await readdir(directory())).filter((name) => name.endsWith('.eml')).sort();
  } catch {
    return [];
  }

  return Promise.all(
    names.map(async (name) => parse(await readFile(path.join(directory(), name), 'utf8'))),
  );
};

export const lastMessage = async () => {
  const messages = await outboxMessages();
  return messages.at(-1) ?? null;
};

/** The six digits the person is meant to type. */
export const codeFromLastEmail = async () => {
  const message = await lastMessage();
  if (!message) throw new Error('no email was sent');

  const code = /\b(\d{6})\b/.exec(message.plain ?? '')?.[1];
  if (!code) throw new Error(`no code in the email: ${message.plain}`);
  return code;
};
