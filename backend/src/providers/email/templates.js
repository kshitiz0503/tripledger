/**
 * Every message the API sends, as plain functions returning `subject`, `text`
 * and `html`. Both bodies are always filled in: some clients show only one, and
 * a text part keeps the message out of spam folders.
 */
const escapeHtml = (value) =>
  String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');

const layout = ({ heading, intro, panel, outro }) => `<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>${escapeHtml(heading)}</title>
  </head>
  <body style="margin:0;padding:24px;background:#f4f6f9;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#14233a;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:12px;overflow:hidden;">
      <tr>
        <td style="padding:28px 28px 8px 28px;">
          <p style="margin:0 0 4px 0;font-size:13px;letter-spacing:0.08em;text-transform:uppercase;color:#7c8799;">Trip Expense &amp; Proof Tracker</p>
          <h1 style="margin:0;font-size:22px;line-height:1.3;">${escapeHtml(heading)}</h1>
        </td>
      </tr>
      <tr>
        <td style="padding:12px 28px 0 28px;font-size:15px;line-height:1.6;">
          <p style="margin:0;">${escapeHtml(intro)}</p>
        </td>
      </tr>
      ${panel}
      <tr>
        <td style="padding:8px 28px 28px 28px;font-size:13px;line-height:1.6;color:#5b6676;">
          <p style="margin:0;">${escapeHtml(outro)}</p>
        </td>
      </tr>
    </table>
  </body>
</html>`;

const codePanel = (code) => `
      <tr>
        <td style="padding:20px 28px;">
          <div style="background:#eef3fd;border:1px solid #d6e2fb;border-radius:10px;padding:18px;text-align:center;">
            <div style="font-size:32px;font-weight:700;letter-spacing:0.22em;font-family:'SFMono-Regular',Consolas,'Liberation Mono',Menlo,monospace;">${escapeHtml(code)}</div>
          </div>
        </td>
      </tr>`;

export const loginCodeEmail = ({ name, code, expiresInMinutes }) => {
  const greeting = name ? `Hello ${name},` : 'Hello,';
  const heading = 'Your sign-in code';
  const intro = `${greeting} use this code to sign in. It works once and expires in ${expiresInMinutes} minutes.`;
  const outro =
    'If you did not ask to sign in, you can ignore this email. Nobody can use the code without your inbox.';

  return {
    subject: `${code} is your sign-in code`,
    text: [
      heading,
      '',
      intro,
      '',
      `    ${code}`,
      '',
      outro,
      '',
      '— Trip Expense & Proof Tracker',
    ].join('\n'),
    html: layout({ heading, intro, panel: codePanel(code), outro }),
  };
};
