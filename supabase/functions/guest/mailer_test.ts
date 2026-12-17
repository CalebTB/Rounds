import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { chooseMailer, DEFAULT_FROM, MailpitMailer, RESEND_URL, ResendMailer, splitAddress } from "./mailer.ts";
import { jsonResponse, scriptedFetch } from "./test_support.ts";

const EMAIL = { to: "alex@example.test", subject: "S", text: "T", html: "<p>H</p>" };

Deno.test("Resend gets the email from the sign-in sender, with the key as bearer", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { id: "e-1" })]);
  await new ResendMailer("re_key", DEFAULT_FROM, fetcher).send(EMAIL);
  assertEquals(calls[0].url, RESEND_URL);
  assertEquals(calls[0].method, "POST");
  assertEquals(calls[0].headers.get("Authorization"), "Bearer re_key");
  assertEquals(JSON.parse(calls[0].body), {
    from: "Rounds <no-reply@mail.roundsapp.net>",
    to: ["alex@example.test"],
    subject: "S",
    text: "T",
    html: "<p>H</p>",
  });
});

Deno.test("Resend saying no throws, without the key or the address", async () => {
  const { fetcher } = scriptedFetch([() => jsonResponse(422, { message: "bad" })]);
  const error = await assertRejects(() => new ResendMailer("re_key", DEFAULT_FROM, fetcher).send(EMAIL));
  assertEquals((error as Error).message, "resend answered 422");
});

Deno.test("Mailpit gets the email through its send API", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { ID: "m-1" })]);
  await new MailpitMailer("http://mailpit:8025/", DEFAULT_FROM, fetcher).send(EMAIL);
  assertEquals(calls[0].url, "http://mailpit:8025/api/v1/send");
  assertEquals(JSON.parse(calls[0].body), {
    From: { Email: "no-reply@mail.roundsapp.net", Name: "Rounds" },
    To: [{ Email: "alex@example.test" }],
    Subject: "S",
    Text: "T",
    HTML: "<p>H</p>",
  });
});

Deno.test("a sender splits into its name and address", () => {
  assertEquals(splitAddress("Rounds <no-reply@mail.roundsapp.net>"), {
    name: "Rounds",
    address: "no-reply@mail.roundsapp.net",
  });
  assertEquals(splitAddress(" a@b.test "), { name: "", address: "a@b.test" });
});

Deno.test("Resend when its key is set, else Mailpit, else none", () => {
  assertEquals(chooseMailer({ resendKey: "re", mailpitUrl: "http://m" }) instanceof ResendMailer, true);
  assertEquals(chooseMailer({ mailpitUrl: "http://m" }) instanceof MailpitMailer, true);
  assertEquals(chooseMailer({}), null);
});
