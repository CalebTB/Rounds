// Tests for the /e/<CODE> link preview, the Pages Function in functions/e/[code].js (Sprint 18
// Part B). Run with: node --test tool/link_preview_test.mjs
// The function is plain JavaScript for Cloudflare Pages; it's copied to an .mjs file here so Node
// loads it as a module. HTMLRewriter is Cloudflare's, so onRequestGet itself is checked with
// `wrangler pages dev web` (docs/sprints/sprint-18-part-b.md); these cover everything it decides.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { copyFileSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const copy = join(mkdtempSync(join(tmpdir(), 'preview-')), 'code.mjs');
copyFileSync(join(here, '..', 'functions', 'e', '[code].js'), copy);
const preview = await import(pathToFileURL(copy).href);

const answer = (status, body) => async () => new Response(JSON.stringify(body), { status });

test('a code is read as the database writes it', () => {
  assert.equal(preview.codeOf('7kq2-xm4t'), '7KQ2XM4T');
  assert.equal(preview.codeOf(' 7KQ2 XM4T '), '7KQ2XM4T');
  assert.equal(preview.codeOf('7KQ2XM4'), null, 'seven characters');
  assert.equal(preview.codeOf('7KQ2XM4O'), null, 'O is never in a code');
  assert.equal(preview.codeOf(undefined), null);
});

test('roundsapp.net asks the live project, anywhere else staging, unless Pages names one', () => {
  assert.match(preview.projectFor(new URL('https://roundsapp.net/e/X'), {}), /jyjgugcyfsbuqwtfzuqo/);
  assert.match(preview.projectFor(new URL('https://dev.rounds.pages.dev/e/X'), {}), /mzmephyzwvhkipmqjeql/);
  assert.equal(preview.projectFor(new URL('https://roundsapp.net/e/X'), { SUPABASE_URL: 'http://127.0.0.1:54321/' }), 'http://127.0.0.1:54321');
});

test('a live link gives its name, asked with the code only', async () => {
  let asked = '';
  const name = await preview.lookUp('7KQ2XM4T', 'https://p.example', async (url) => {
    asked = url;
    return answer(200, { status: 'live', title: '  Sam’s 30th ' })();
  });
  assert.equal(name, 'Sam’s 30th');
  assert.equal(asked, 'https://p.example/functions/v1/guest?preview=7KQ2XM4T');
});

test('anything else gives the plain preview, and never throws', async () => {
  assert.equal(await preview.lookUp('7KQ2XM4T', 'p', answer(200, { status: 'plain' })), null);
  assert.equal(await preview.lookUp('7KQ2XM4T', 'p', answer(200, { status: 'live', title: '' })), null);
  assert.equal(await preview.lookUp('7KQ2XM4T', 'p', answer(500, { error: 'server_error' })), null);
  assert.equal(await preview.lookUp('7KQ2XM4T', 'p', async () => { throw new Error('offline'); }), null);
  assert.equal(await preview.lookUp('7KQ2XM4T', 'p', async () => new Response('not json')), null);
  let asked = false;
  assert.equal(await preview.lookUp(null, 'p', async () => { asked = true; }), null);
  assert.equal(asked, false, 'no code, no request');
});

test('the preview has the name, the card image and the words, and nothing else about the event', () => {
  const tags = preview.previewTags('Sam’s 30th', new URL('https://roundsapp.net/e/7KQ2XM4T?x=1'));
  assert.equal(tags.title, 'Rounds · Sam’s 30th');
  assert.match(tags.meta, /<meta property="og:title" content="Sam’s 30th">/);
  assert.match(tags.meta, /<meta property="og:description" content="You’re invited on Rounds">/);
  assert.match(tags.meta, /<meta property="og:image" content="https:\/\/roundsapp.net\/og-image.png">/);
  assert.match(tags.meta, /<meta property="og:url" content="https:\/\/roundsapp.net\/e\/7KQ2XM4T">/);
  assert.match(tags.meta, /twitter:card" content="summary_large_image"/);
});

test('the plain preview keeps the page title and says Rounds', () => {
  const tags = preview.previewTags(null, new URL('https://roundsapp.net/e/7KQ2XM4T'));
  assert.equal(tags.title, null);
  assert.match(tags.meta, /og:title" content="Rounds"/);
});

test('a name is written as text, never as HTML', () => {
  const tags = preview.previewTags('Tom & "Jerry" <script>', new URL('https://roundsapp.net/e/7KQ2XM4T'));
  assert.match(tags.meta, /content="Tom &amp; &quot;Jerry&quot; &lt;script&gt;"/);
  assert.doesNotMatch(tags.meta, /<script>/);
});
