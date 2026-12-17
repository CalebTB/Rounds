// roundsapp.net/e/<CODE>: the link preview (Sprint 18 Part B, Builds line 8). A Cloudflare Pages
// Function: Pages runs it for /e/<CODE> before serving the guest page (web/e/index.html, which
// web/_redirects rewrites every /e/* to). It writes the event's name, and nothing else about it,
// into the page's og:title and <title>, with the Rounds card image and "You're invited on Rounds",
// for Messages, WhatsApp, Slack and the like. A cancelled, ended or unknown link, or a lookup that
// fails, gets the plain Rounds preview. The page itself is never held up for long or broken.
//
// The name comes from the guest function's preview read (GET guest?preview=<CODE>,
// guest_preview): the name only, with its own shared limit, since this runs on Cloudflare's
// servers and has no visitor's address to count by (Part A, A6). Answers are cached for a few
// minutes at Cloudflare, so a busy link asks once.
//
// SUPABASE_URL, a Pages environment variable, names the project to ask; unset, roundsapp.net
// asks the live project and any other address (Pages' preview of dev) asks staging.

const LIVE_HOST = 'roundsapp.net';
const LIVE_URL = 'https://jyjgugcyfsbuqwtfzuqo.supabase.co';
const STAGING_URL = 'https://mzmephyzwvhkipmqjeql.supabase.co';
const CODE_SHAPE = /^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$/;
const LOOKUP_MS = 1500;
const CACHE_S = 300;
const TITLE_MAX = 120;

export const WORDS = {
  invited: 'You’re invited on Rounds',
  plainTitle: 'Rounds',
  pageTitle: (name) => 'Rounds · ' + name,
  imageAlt: 'Rounds: plans for your friend group',
};

/** The link's code, as the database writes it, or null when it can't be one. */
export function codeOf(raw) {
  const code = String(raw || '').replace(/[\s-]+/g, '').toUpperCase();
  return CODE_SHAPE.test(code) ? code : null;
}

/** The project to ask, from the Pages setting or the address the page is served on. */
export function projectFor(url, env) {
  if (env && env.SUPABASE_URL) return env.SUPABASE_URL.replace(/\/$/, '');
  return url.hostname === LIVE_HOST ? LIVE_URL : STAGING_URL;
}

/** The event's name for a live link, or null for the plain preview. Never throws. */
export async function lookUp(code, project, fetcher = fetch) {
  if (!code) return null;
  try {
    const response = await fetcher(project + '/functions/v1/guest?preview=' + code, {
      headers: { Accept: 'application/json' },
      signal: AbortSignal.timeout(LOOKUP_MS),
      cf: { cacheTtl: CACHE_S, cacheEverything: true },
    });
    if (!response.ok) return null;
    const body = await response.json();
    const title = body && body.status === 'live' && typeof body.title === 'string' ? body.title.trim() : '';
    return title ? title.slice(0, TITLE_MAX) : null;
  } catch {
    return null;
  }
}

export function escapeHtml(text) {
  return String(text).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
}

/** The preview's tags for a name (or null: the plain preview), and the page's <title> (null: as it is). */
export function previewTags(name, url) {
  const image = url.origin + '/og-image.png';
  const page = url.origin + url.pathname;
  const tags = [
    ['property', 'og:title', name || WORDS.plainTitle],
    ['property', 'og:description', WORDS.invited],
    ['property', 'og:site_name', WORDS.plainTitle],
    ['property', 'og:type', 'website'],
    ['property', 'og:url', page],
    ['property', 'og:image', image],
    ['property', 'og:image:width', '1200'],
    ['property', 'og:image:height', '630'],
    ['property', 'og:image:alt', WORDS.imageAlt],
    ['name', 'twitter:card', 'summary_large_image'],
  ];
  return {
    title: name ? WORDS.pageTitle(name) : null,
    meta: tags.map(([kind, key, value]) => `<meta ${kind}="${key}" content="${escapeHtml(value)}">`).join('\n'),
  };
}

export async function onRequestGet(context) {
  const { request, env, params, next } = context;
  const url = new URL(request.url);
  let page = await next();
  // Pages' own rewrite (/e/* to /e/) normally answers next(); if it didn't, ask for the page itself.
  if (page.status === 404 && env.ASSETS) page = await env.ASSETS.fetch(new URL('/e/', url));
  if (!page.ok || !(page.headers.get('Content-Type') || '').includes('text/html')) return page;

  const name = await lookUp(codeOf(params.code), projectFor(url, env));
  const tags = previewTags(name, url);
  const rewriter = new HTMLRewriter()
    .on('meta[property^="og:"], meta[name^="twitter:"]', { element: (el) => el.remove() })
    .on('head', { element: (el) => el.append(tags.meta, { html: true }) });
  if (tags.title) rewriter.on('title', { element: (el) => el.setInnerContent(tags.title) });

  const answer = rewriter.transform(page);
  const headers = new Headers(answer.headers);
  headers.set('X-Robots-Tag', 'noindex');
  headers.set('Cache-Control', 'no-store');
  return new Response(answer.body, { status: answer.status, headers });
}
