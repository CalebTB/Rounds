// Sending a code by email: through Resend (the same sender as sign-in,
// mail.roundsapp.net) when RESEND_API_KEY is set, or to the local stack's
// Mailpit when MAILPIT_URL is set. Never logs an address, a code or a key.

export type Email = { to: string; subject: string; text: string; html: string };

export interface Mailer {
  /** Resolves once the email is handed over; throws when it can't be. */
  send(email: Email): Promise<void>;
}

/** The sender, as sign-in sends: a name and an address. */
export const DEFAULT_FROM = "Rounds <no-reply@mail.roundsapp.net>";
export const RESEND_URL = "https://api.resend.com/emails";

export class ResendMailer implements Mailer {
  constructor(
    private readonly apiKey: string,
    private readonly from: string = DEFAULT_FROM,
    private readonly fetcher: typeof fetch = fetch,
  ) {}

  async send(email: Email): Promise<void> {
    const response = await this.fetcher(RESEND_URL, {
      method: "POST",
      headers: { Authorization: `Bearer ${this.apiKey}`, "Content-Type": "application/json" },
      body: JSON.stringify({ from: this.from, to: [email.to], subject: email.subject, text: email.text, html: email.html }),
    });
    await response.body?.cancel();
    if (!response.ok) throw new Error(`resend answered ${response.status}`);
  }
}

/** Mailpit's own send API (POST /api/v1/send), for the local stack only. */
export class MailpitMailer implements Mailer {
  private readonly url: string;

  constructor(base: string, private readonly from: string = DEFAULT_FROM, private readonly fetcher: typeof fetch = fetch) {
    this.url = `${base.replace(/\/+$/, "")}/api/v1/send`;
  }

  async send(email: Email): Promise<void> {
    const sender = splitAddress(this.from);
    const response = await this.fetcher(this.url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        From: { Email: sender.address, Name: sender.name },
        To: [{ Email: email.to }],
        Subject: email.subject,
        Text: email.text,
        HTML: email.html,
      }),
    });
    await response.body?.cancel();
    if (!response.ok) throw new Error(`mailpit answered ${response.status}`);
  }
}

/** "Name <address>" into its parts; a bare address has no name. */
export function splitAddress(value: string): { name: string; address: string } {
  const match = value.match(/^\s*(.*?)\s*<([^>]+)>\s*$/);
  return match ? { name: match[1], address: match[2].trim() } : { name: "", address: value.trim() };
}

/** Resend when its key is set, else Mailpit when its address is, else none. */
export function chooseMailer(
  settings: { resendKey?: string; mailpitUrl?: string; from?: string },
  fetcher: typeof fetch = fetch,
): Mailer | null {
  const from = settings.from?.trim() || DEFAULT_FROM;
  if (settings.resendKey) return new ResendMailer(settings.resendKey, from, fetcher);
  if (settings.mailpitUrl) return new MailpitMailer(settings.mailpitUrl, from, fetcher);
  return null;
}
