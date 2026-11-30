import { immediateLagMs, recentMaxLagMs, startLagSampler } from '@/lib/event-loop-lag';

/**
 * Liveness: is the Node event loop responsive? (task 185)
 *
 * The 2026-11-29 outages were a web process that never crashed: its health
 * check (GET /en/ with a 5 s timeout) kept passing while the event loop was
 * saturated and Cloudflare gave up on real requests. This endpoint answers the
 * narrower question a restart policy needs — 503 when the loop is lagging by
 * more than LAG_LIMIT_MS, 200 otherwise — without rendering a page or touching
 * the database.
 *
 * `/api` is outside the proxy matcher (proxy.ts), so there is no locale
 * redirect. Never cached, never indexed.
 */
export const dynamic = 'force-dynamic';

const LAG_LIMIT_MS = 1500;

startLagSampler();

export async function GET(): Promise<Response> {
  const immediate = await immediateLagMs();
  const lagMs = Math.round(Math.max(immediate, recentMaxLagMs()));
  const ok = lagMs <= LAG_LIMIT_MS;
  return Response.json(
    { status: ok ? 'ok' : 'lagging', lagMs, limitMs: LAG_LIMIT_MS },
    {
      status: ok ? 200 : 503,
      headers: {
        'Cache-Control': 'no-store',
        'X-Robots-Tag': 'noindex, nofollow',
      },
    },
  );
}
