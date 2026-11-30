import { db } from '@/lib/db';
import { sql } from 'drizzle-orm';

/**
 * Structured, queryable logging into Neon `app_log`.
 *
 * Why this exists: Vercel does NOT retain runtime logs, and `vercel logs` emits
 * nothing in non-interactive shells (CI, crons, this agent). During the
 * 2026-06 ISR investigation we were effectively blind — every diagnosis needed
 * an ad-hoc Neon table. This is the permanent replacement: anything worth seeing
 * later (server errors, revalidations, notable events) lands in one indexed
 * table you can query from anywhere (see `scripts/logs.mjs`).
 *
 * Best-effort: `logEvent` NEVER throws — a logging failure must not break the
 * request it is describing. For comprehensive raw runtime capture (every
 * console line / edge log), see the Log Drain receiver at
 * `app/api/log-drain/route.ts`, which writes to `vercel_log`.
 */
export type LogLevel = 'debug' | 'info' | 'warn' | 'error';

export interface LogInput {
  level?: LogLevel;
  /** Short stable identifier, e.g. `render_error`, `revalidate`, `redirect`. */
  event: string;
  /** Where it came from, e.g. `instrumentation`, `revalidate`, `app`. */
  source?: string;
  path?: string | null;
  locale?: string | null;
  status?: number | null;
  digest?: string | null;
  msg?: string | null;
  stack?: string | null;
  meta?: unknown;
}

/** At most one "insert failed" line per this many ms per process — no flood, no loop. */
export const LOG_FAILURE_THROTTLE_MS = 60_000;
let lastLogFailureAt = Number.NEGATIVE_INFINITY;

/** Test hook: forget the throttle window. */
export function resetLogFailureThrottle(): void {
  lastLogFailureAt = Number.NEGATIVE_INFINITY;
}

/**
 * One line naming WHY the insert failed (DI-46: a missing `app_log` table was silently eating
 * every render error). Only the error's name / SQLSTATE code / message — never the row that was
 * being inserted. A message that carries the query text ("Failed query: …params…") is dropped.
 */
function reportLogFailure(err: unknown): void {
  const now = Date.now();
  if (now - lastLogFailureAt < LOG_FAILURE_THROTTLE_MS) return;
  lastLogFailureAt = now;
  try {
    const e = err as { name?: unknown; code?: unknown; message?: unknown } | null;
    const raw = typeof e?.message === 'string' ? e.message : String(err);
    const message = /failed query|params:|insert into/i.test(raw) ? '(message omitted: contains query text)' : raw.slice(0, 300);
    const code = typeof e?.code === 'string' ? ` [${e.code}]` : '';
    console.error(`[app_log] insert failed: ${String(e?.name ?? 'Error')}${code}: ${message}`);
  } catch {
    /* never let reporting throw */
  }
}

/** Best-effort insert into `app_log`. Never throws. */
export async function logEvent(input: LogInput): Promise<void> {
  try {
    await db.execute(sql`
      INSERT INTO app_log (level, event, source, path, locale, status, digest, msg, stack, meta)
      VALUES (
        ${input.level ?? 'info'},
        ${input.event},
        ${input.source ?? null},
        ${input.path ?? null},
        ${input.locale ?? null},
        ${input.status ?? null},
        ${input.digest ?? null},
        ${input.msg != null ? String(input.msg).slice(0, 1000) : null},
        ${input.stack != null ? String(input.stack).slice(0, 4000) : null},
        ${input.meta != null ? JSON.stringify(input.meta) : null}::jsonb
      )
    `);
  } catch (err) {
    /* logging is best-effort — never break the caller; say why once a minute at most */
    reportLogFailure(err);
  }
}

/** Convenience: derive the locale from a `/xx/...` path's first segment. */
export function localeFromPath(path?: string | null): string | null {
  if (!path) return null;
  const seg = path.split('/').filter(Boolean)[0];
  return seg || null;
}

export type ReqInfo = { path?: string; method?: string };
export type ReqContext = { routePath?: string; routeType?: string; renderSource?: string };

/**
 * One structured stderr line per render error (DI-46). Next prints a render error's stack as
 * `at ignore-listed frames` and the request path nowhere, and `app_log` is not guaranteed to
 * exist — so this line, in the container log, is what names the route and the real frames.
 * Deliberately NOT logged: headers, cookies, the query string, the request body. The caller wraps
 * it in try/catch (JSON.stringify can throw on an exotic error object).
 */
export function renderErrorLogLine(error: unknown, request: ReqInfo, context: ReqContext): string {
  const e = error as (Error & { digest?: string }) | null;
  const rawPath = request?.path ?? null;
  return JSON.stringify({
    event: 'render_error',
    path: rawPath ? rawPath.split(/[?#]/)[0] : null,
    method: request?.method ?? null,
    routePath: context?.routePath ?? null,
    routeType: context?.routeType ?? null,
    renderSource: context?.renderSource ?? null,
    digest: e?.digest ?? null,
    name: e?.name ?? null,
    message: e?.message ?? String(error),
    stack: e?.stack ?? null,
  });
}
