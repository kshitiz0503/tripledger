import { env } from '../../config/env.js';
import { fileEmail } from './file.js';
import { smtpEmail } from './smtp.js';

/**
 * The one place that knows how mail leaves the application. `smtp` reaches
 * Gmail, SES, Mailgun, Postmark and anything else that speaks SMTP, so adding a
 * vendor is a matter of settings rather than code.
 */
const DRIVERS = { file: fileEmail, smtp: smtpEmail };

export const email = DRIVERS[env.EMAIL_DRIVER];
