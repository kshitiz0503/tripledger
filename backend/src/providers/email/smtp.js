import nodemailer from 'nodemailer';
import { env } from '../../config/env.js';
import { ApiError } from '../../shared/ApiError.js';
import { logger } from '../../shared/logger.js';

let transport;

/**
 * Built once, on the first send rather than at import, so a missing SMTP setting
 * is reported by the request that needed it instead of stopping the whole API.
 */
const transporter = () => {
  if (transport) return transport;

  if (!env.SMTP_HOST) {
    throw ApiError.server('Email is not configured. Set SMTP_HOST, or use EMAIL_DRIVER=file.');
  }

  transport = nodemailer.createTransport({
    host: env.SMTP_HOST,
    port: env.SMTP_PORT,
    secure: env.SMTP_SECURE,
    auth: env.SMTP_USER ? { user: env.SMTP_USER, pass: env.SMTP_PASSWORD } : undefined,
  });

  return transport;
};

export const smtpEmail = {
  driver: 'smtp',

  async send({ to, subject, text, html }) {
    const result = await transporter().sendMail({
      from: env.EMAIL_FROM,
      to,
      subject,
      text,
      html,
    });

    // The id only, never the recipient or the body.
    logger.info({ driver: 'smtp', messageId: result.messageId }, 'email sent');
    return { messageId: result.messageId };
  },
};
