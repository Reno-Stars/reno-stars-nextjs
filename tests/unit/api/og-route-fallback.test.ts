// @vitest-environment node
import { describe, it, expect, vi, beforeAll, beforeEach, afterEach } from 'vitest';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { NextRequest } from 'next/server';

/**
 * /api/og must answer 200 + a PNG for every title the site links as og:image.
 *
 * 2026-12-17: first every ar/fa og:image answered 502 (the renderer throws
 * "lookupType: 5 - substFormat: 3 is not yet supported" on Arabic-script text,
 * inside the response stream after the 200 headers); from ~19:00 PT every
 * uncached render failed, English included. A fallback drawn by the same
 * renderer would have failed too, so the fallback is a pre-made PNG
 * (lib/og/og-fallback.png, inlined as base64) returned byte-for-byte.
 *
 * No network here: the jsDelivr Inter fonts are replaced by the Latin Noto Sans
 * bundled with @vercel/og, and Google Fonts answers 404 (glyphs render as
 * boxes). Failures are injected through a next/og mock, the way they surface
 * for real: an error in the body stream after a 200, or a renderer that throws.
 */

type RenderMode = 'real' | 'fail-once-in-stream' | 'always-fail-in-stream' | 'always-throw';
let mode: RenderMode = 'real';
let renders = 0;

function streamError(): Response {
  return new Response(new ReadableStream({
    start(c) { c.error(new Error('lookupType: 5 - substFormat: 3 is not yet supported')); },
  }), { status: 200, headers: { 'content-type': 'image/png' } });
}

vi.mock('next/og', async (importOriginal) => {
  const real = await importOriginal<typeof import('next/og')>();
  class ImageResponse extends real.ImageResponse {
    constructor(...args: ConstructorParameters<typeof real.ImageResponse>) {
      renders += 1;
      if (mode === 'always-throw') throw new Error('renderer unavailable (simulated)');
      super(...args);
      if (mode === 'always-fail-in-stream') return streamError() as unknown as ImageResponse;
      if (mode === 'fail-once-in-stream') {
        mode = 'real';
        return streamError() as unknown as ImageResponse;
      }
    }
  }
  return { ...real, ImageResponse };
});

const NOTO = readFileSync(
  join(process.cwd(), 'node_modules/next/dist/compiled/@vercel/og/noto-sans-v27-latin-regular.ttf'),
);
const STATIC_PNG = new Uint8Array(readFileSync(join(process.cwd(), 'lib/og/og-fallback.png')));
const PNG_MAGIC = [0x89, 0x50, 0x4e, 0x47];

let fontsDown = false;
beforeAll(() => {
  vi.stubGlobal('fetch', vi.fn(async (url: string) => {
    if (String(url).includes('cdn.jsdelivr.net')) {
      if (fontsDown) throw new TypeError('fetch failed (simulated)');
      return new Response(NOTO);
    }
    return new Response('', { status: 404 });
  }));
});
beforeEach(() => { mode = 'real'; renders = 0; fontsDown = false; });
afterEach(() => { vi.restoreAllMocks(); });

async function og(title: string, subtitle?: string) {
  const { GET } = await import('@/app/api/og/route');
  const q = new URLSearchParams({ title, ...(subtitle ? { subtitle } : {}) });
  const res = await GET(new NextRequest(`https://www.reno-stars.com/api/og/?${q}`));
  const bytes = new Uint8Array(await res.arrayBuffer());
  return { res, bytes };
}

function expectStaticFallback(res: Response, bytes: Uint8Array) {
  expect(res.status).toBe(200);
  expect(res.headers.get('content-type')).toBe('image/png');
  expect(res.headers.get('cache-control')).toContain('max-age=86400');
  expect(res.headers.get('cache-control')).not.toContain('immutable');
  // Byte-for-byte the committed asset — not a fresh ImageResponse output.
  expect(Buffer.from(bytes).equals(Buffer.from(STATIC_PNG))).toBe(true);
}

const CASES: Array<[string, string, string?]> = [
  ['en', '5.0-Star Vancouver Renovation Contractor | Reno Stars'],
  ['fr', 'Rénovation de cuisine à Vancouver'],
  ['zh', '5.0分温哥华装修公司 | 聚星装修 Reno Stars'],
  ['hi', '5.0 रेटिंग वैंकूवर नवीनीकरण ठेकेदार | Reno Stars'],
  ['fa', 'پیمانکار بازسازی ونکوور با امتیاز 5.0 | Reno Stars',
    'امتیاز 5.0/5 از 95 نظر در Google. بازسازی آشپزخانه، حمام، زیرزمین و کل منزل در مترو ونکوور. پیش‌فاکتور رایگان.'],
  ['ar', 'تجديد المطبخ في فانكوفر'],
  ['ar-home', 'مقاول تجديد في فانكوفر بتقييم 5.0 | Reno Stars',
    'تقييم 5.0/5 من 95 مراجعة على Google. تجديد المطابخ والحمامات والمنزل بالكامل في مترو فانكوفر. عرض أسعار مجاني.'],
];

describe('static fallback asset', () => {
  it('the inlined base64 is exactly lib/og/og-fallback.png, a 1200×630 PNG', async () => {
    const { OG_FALLBACK_PNG_BASE64 } = await import('@/lib/og/og-fallback-png');
    const decoded = Buffer.from(OG_FALLBACK_PNG_BASE64, 'base64');
    expect(decoded.equals(Buffer.from(STATIC_PNG))).toBe(true);
    expect(Array.from(STATIC_PNG.slice(0, 4))).toEqual(PNG_MAGIC);
    const ihdr = Buffer.from(STATIC_PNG.slice(16, 24));
    expect([ihdr.readUInt32BE(0), ihdr.readUInt32BE(4)]).toEqual([1200, 630]);
  });
});

describe('/api/og renders normally', () => {
  it.each(CASES)('%s title → 200 rendered PNG', async (_name, title, subtitle) => {
    const { res, bytes } = await og(title, subtitle);
    expect(res.status).toBe(200);
    expect(res.headers.get('content-type')).toBe('image/png');
    expect(Array.from(bytes.slice(0, 4))).toEqual(PNG_MAGIC);
    expect(bytes.length).toBeGreaterThan(1000);
    expect(Buffer.from(bytes).equals(Buffer.from(STATIC_PNG))).toBe(false);
  }, 30_000);

  it('a fresh English title keeps the year-long immutable cache', async () => {
    const { res, bytes } = await og('Kitchen Renovation Vancouver');
    expect(res.headers.get('cache-control')).toBe('public, immutable, no-transform, max-age=31536000, s-maxage=31536000');
    expect(res.headers.get('cdn-cache-control')).toBe('public, max-age=31536000');
    expect(Buffer.from(bytes).equals(Buffer.from(STATIC_PNG))).toBe(false);
    expect(renders).toBe(1);
  }, 30_000);
});

describe('/api/og falls back to the static PNG', () => {
  it('one render failing mid-stream → static PNG, 1-day cache, logged, no second render', async () => {
    const log = vi.spyOn(console, 'error').mockImplementation(() => {});
    mode = 'fail-once-in-stream';
    const { res, bytes } = await og('تجديد المطبخ في فانكوفر');
    expectStaticFallback(res, bytes);
    expect(renders).toBe(1);
    expect(log).toHaveBeenCalledWith('[api/og] serving static fallback',
      expect.objectContaining({ stage: 'render', title: 'تجديد المطبخ في فانكوفر' }));
  }, 30_000);

  it('renderer broken for every request (stream errors) → static PNG each time', async () => {
    vi.spyOn(console, 'error').mockImplementation(() => {});
    mode = 'always-fail-in-stream';
    for (const title of ['ClaudeCheck English', 'Kitchen Renovation Vancouver']) {
      const { res, bytes } = await og(title);
      expectStaticFallback(res, bytes);
    }
    expect(renders).toBe(2); // one attempt per request; the fallback itself never renders
  }, 30_000);

  it('renderer unusable (ImageResponse throws) → static PNG', async () => {
    vi.spyOn(console, 'error').mockImplementation(() => {});
    mode = 'always-throw';
    const { res, bytes } = await og('ClaudeCheck English');
    expectStaticFallback(res, bytes);
  }, 30_000);

  it('fonts unavailable → static PNG without attempting a render', async () => {
    const log = vi.spyOn(console, 'error').mockImplementation(() => {});
    vi.resetModules(); // drop the memoized fonts from earlier tests
    fontsDown = true;
    const { res, bytes } = await og('ClaudeCheck English');
    expectStaticFallback(res, bytes);
    expect(renders).toBe(0);
    expect(log).toHaveBeenCalledWith('[api/og] serving static fallback', expect.objectContaining({ stage: 'fonts' }));
  }, 30_000);

  it('the fallback path survives its own failure (logging throws) → still the static PNG', async () => {
    vi.spyOn(console, 'error').mockImplementation(() => { throw new Error('log sink down'); });
    mode = 'always-throw';
    const { res, bytes } = await og('ClaudeCheck English');
    expectStaticFallback(res, bytes);
  }, 30_000);
});
