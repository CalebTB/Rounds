// The words of the two code emails. The guest's names the event and nothing
// else about it (Sprint 18, Decided Dec 12). Plain text and a small HTML
// version; the event's name is escaped in the HTML.

import type { Email } from "./mailer.ts";

/** "Keep this for the app": the code a web guest types on the event's page. */
export function guestCodeEmail(to: string, code: string, eventTitle: string): Email {
  const subject = `${code} is your Rounds code`;
  const lead = `Here is your code to keep your answer to “${eventTitle}” for the Rounds app.`;
  return build(to, subject, lead, code);
}

/** "Answered an invite on the web?": the code a signed-in person types in the app. */
export function accountCodeEmail(to: string, code: string): Email {
  const subject = `${code} is your Rounds code`;
  const lead = "Here is your code to bring the invites you answered on the web into Rounds.";
  return build(to, subject, lead, code);
}

const AFTER = "It works for 10 minutes. If you didn't ask for it, you can ignore this email.";

function build(to: string, subject: string, lead: string, code: string): Email {
  return {
    to,
    subject,
    text: `${lead}\n\n${code}\n\n${AFTER}\n`,
    html: `<p>${escape(lead)}</p><p style="font-size:28px;font-weight:700;letter-spacing:4px">${code}</p>` +
      `<p>${escape(AFTER)}</p>`,
  };
}

function escape(text: string): string {
  return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}
