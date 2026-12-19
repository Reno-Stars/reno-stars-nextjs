import { ImageResponse } from 'next/og';
import { NextRequest } from 'next/server';
// Brand palette SSOT — same NAVY/GOLD/SURFACE the site UI uses.
import { NAVY, GOLD, SURFACE } from '@/lib/theme';
import { OG_FALLBACK_PNG_BASE64 } from '@/lib/og/og-fallback-png';

export const runtime = 'edge';

const FONT_BOLD_URL =
  'https://cdn.jsdelivr.net/fontsource/fonts/inter@5.1.1/latin-700-normal.ttf';
const FONT_REGULAR_URL =
  'https://cdn.jsdelivr.net/fontsource/fonts/inter@5.1.1/latin-400-normal.ttf';

// Cache the SUCCESSFUL font bytes only. A module-level `fetch().then()` promise
// caches its REJECTION forever — one CDN blip at process boot would degrade
// every OG image for the process lifetime. This memo re-fetches after a failure.
let fontCache: Promise<[ArrayBuffer, ArrayBuffer]> | null = null;
function loadFonts(): Promise<[ArrayBuffer, ArrayBuffer]> {
  if (fontCache) return fontCache;
  const p = Promise.all([
    fetch(FONT_BOLD_URL).then((res) => res.arrayBuffer()),
    fetch(FONT_REGULAR_URL).then((res) => res.arrayBuffer()),
  ]) as Promise<[ArrayBuffer, ArrayBuffer]>;
  fontCache = p;
  p.catch(() => { if (fontCache === p) fontCache = null; }); // drop failed memo → retry next request
  return p;
}

const OG_SIZE = { width: 1200, height: 630 } as const;

// Immutable for a good render; the static fallback is cached for a day only,
// so once the renderer works again the real image replaces the placeholder
// instead of the placeholder being pinned for a year.
const CACHE_OK = {
  'Cache-Control': 'public, immutable, no-transform, max-age=31536000, s-maxage=31536000',
  'CDN-Cache-Control': 'public, max-age=31536000',
};
const CACHE_FALLBACK = {
  'Cache-Control': 'public, no-transform, max-age=86400, s-maxage=86400',
  'CDN-Cache-Control': 'public, max-age=86400',
};

/**
 * next/og renders INSIDE the response stream, after the 200 headers are sent,
 * so a render error cannot be caught around `new ImageResponse()` — the stream
 * aborts and Cloudflare answers 502. Seen live 2026-12-17: every ar/fa page's
 * og:image 502s. Cause (reproduced locally with the same @vercel/og build):
 * for glyphs Inter lacks, @vercel/og fetches a Google Fonts subset of Noto
 * Sans Arabic for the text's characters; when the subset carries a GSUB lookup
 * satori cannot parse, it throws "lookupType: 5 - substFormat: 3 is not yet
 * supported". Alef–lam pairs (ال / لا) always hit it, other Arabic-script
 * strings depend on the subset. Buffering the PNG makes the error catchable.
 */
async function renderPng(...args: ConstructorParameters<typeof ImageResponse>): Promise<ArrayBuffer> {
  return new ImageResponse(...args).arrayBuffer();
}

function pngResponse(png: BodyInit, cache: Record<string, string>): Response {
  return new Response(png, { status: 200, headers: { 'Content-Type': 'image/png', ...cache } });
}

// Decoded once per process. `atob` exists in the edge runtime and in Node, and
// the bytes are part of the bundle — no file read, no font, no render.
const OG_FALLBACK_PNG = Uint8Array.from(atob(OG_FALLBACK_PNG_BASE64), (c) => c.charCodeAt(0));

/**
 * The fallback is a PRE-MADE PNG, never another ImageResponse: from ~19:00 PT
 * 2026-12-17 every uncached render failed (English too), so a fallback drawn
 * by the same renderer would have failed with it. Nothing on this path can
 * throw except the log call, which is guarded so the image still goes out.
 */
function staticFallback(stage: 'fonts' | 'render' | 'unexpected', err: unknown, title?: string): Response {
  try {
    console.error('[api/og] serving static fallback', { stage, title, error: String(err) });
  } catch {
    // logging must never cost the response
  }
  return pngResponse(OG_FALLBACK_PNG.slice(), CACHE_FALLBACK);
}

export async function GET(request: NextRequest) {
  try {
    return await renderOg(request);
  } catch (err) {
    // Anything renderOg did not anticipate still ends in an image, not a 5xx.
    return staticFallback('unexpected', err);
  }
}

async function renderOg(request: NextRequest): Promise<Response> {
  let boldFont: ArrayBuffer;
  let regularFont: ArrayBuffer;
  try {
    [boldFont, regularFont] = await loadFonts();
  } catch (err) {
    // Font CDN unavailable — no render is attempted at all.
    return staticFallback('fonts', err);
  }

  const { searchParams } = request.nextUrl;

  const title = (searchParams.get('title') || 'Reno Stars').slice(0, 100);
  const subtitle = (searchParams.get('subtitle') || '').slice(0, 150);

  const element = (
      <div
        style={{
          width: '100%',
          height: '100%',
          display: 'flex',
          flexDirection: 'column',
          backgroundColor: NAVY,
          padding: '60px 80px',
          fontFamily: 'Inter',
          position: 'relative',
        }}
      >
        {/* Gold accent bar at top */}
        <div
          style={{
            position: 'absolute',
            top: 0,
            left: 0,
            right: 0,
            height: '6px',
            backgroundColor: GOLD,
            display: 'flex',
          }}
        />

        {/* Brand */}
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: '16px',
            marginBottom: '40px',
          }}
        >
          <div
            style={{
              width: '48px',
              height: '48px',
              backgroundColor: GOLD,
              borderRadius: '8px',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              fontSize: '28px',
              color: 'white',
              fontWeight: 700,
            }}
          >
            R
          </div>
          <span
            style={{
              fontSize: '28px',
              fontWeight: 700,
              color: GOLD,
              letterSpacing: '3px',
              textTransform: 'uppercase' as const,
            }}
          >
            Reno Stars
          </span>
        </div>

        {/* Title */}
        <div
          style={{
            display: 'flex',
            flexDirection: 'column',
            flex: 1,
            justifyContent: 'center',
            gap: '20px',
          }}
        >
          <div
            style={{
              fontSize: title.length > 40 ? 48 : 56,
              fontWeight: 700,
              color: 'white',
              lineHeight: 1.2,
              maxWidth: '900px',
            }}
          >
            {title}
          </div>
          {subtitle && (
            <div
              style={{
                fontSize: 24,
                fontWeight: 400,
                color: SURFACE,
                lineHeight: 1.4,
                maxWidth: '800px',
              }}
            >
              {subtitle}
            </div>
          )}
        </div>

        {/* Bottom accent */}
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: '12px',
          }}
        >
          <div
            style={{
              height: '3px',
              width: '60px',
              backgroundColor: GOLD,
              display: 'flex',
            }}
          />
          <span
            style={{
              fontSize: 16,
              fontWeight: 400,
              color: SURFACE,
              opacity: 0.8,
            }}
          >
            Vancouver Renovation Contractor
          </span>
        </div>
      </div>
  );

  try {
    const png = await renderPng(element, {
      ...OG_SIZE,
      fonts: [
        { name: 'Inter', data: boldFont, style: 'normal', weight: 700 },
        { name: 'Inter', data: regularFont, style: 'normal', weight: 400 },
      ],
    });
    // Maximum aggressive edge caching — OG images for a given (title, subtitle)
    // tuple never change, so they are served from CDN forever after the first
    // generation.
    return pngResponse(png, CACHE_OK);
  } catch (err) {
    return staticFallback('render', err, title);
  }
}
