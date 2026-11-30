import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';

const execute = vi.fn();
vi.mock('@/lib/db', () => ({ db: { execute: (...a: unknown[]) => execute(...a) } }));

import { logEvent, renderErrorLogLine, resetLogFailureThrottle, LOG_FAILURE_THROTTLE_MS } from '@/lib/log';
import { onRequestError } from '@/instrumentation';

/**
 * DI-46 diagnostics: a render error must reach stderr with its route and real stack, and a failed
 * `app_log` insert must say why — without logging the query string, headers or the inserted row.
 */
describe('renderErrorLogLine', () => {
  it('carries path (no query/hash), method, route, digest, name, message and the full stack', () => {
    const err = Object.assign(new TypeError('controller[kState].transformAlgorithm is not a function'), { digest: '3195002675' });
    const line = JSON.parse(renderErrorLogLine(
      err,
      { path: '/en/services/kitchen/burnaby/?utm_source=x&email=a%40b.c#top', method: 'GET' },
      { routePath: '/[locale]/services/[service-slug]/[city]', routeType: 'render', renderSource: 'react-server-components' },
    ));
    expect(line).toEqual({
      event: 'render_error',
      path: '/en/services/kitchen/burnaby/',
      method: 'GET',
      routePath: '/[locale]/services/[service-slug]/[city]',
      routeType: 'render',
      renderSource: 'react-server-components',
      digest: '3195002675',
      name: 'TypeError',
      message: 'controller[kState].transformAlgorithm is not a function',
      stack: err.stack,
    });
    expect(JSON.stringify(line)).not.toMatch(/utm_source|email|%40/);
  });

  it('only knows the fields it is given — no headers or cookies can appear', () => {
    const req = { path: '/zh/', method: 'GET', headers: { cookie: 'sid=secret', authorization: 'Bearer t' } };
    const line = renderErrorLogLine(new Error('x'), req as never, {});
    expect(line).not.toMatch(/cookie|sid=secret|authorization|Bearer/i);
  });

  it('tolerates a non-Error throw and missing request/context', () => {
    const line = JSON.parse(renderErrorLogLine('boom', undefined as never, undefined as never));
    expect(line).toMatchObject({ event: 'render_error', path: null, method: null, digest: null, message: 'boom', stack: null });
  });
});

describe('onRequestError', () => {
  let spy: ReturnType<typeof vi.spyOn>;
  beforeEach(() => {
    execute.mockReset().mockResolvedValue(undefined);
    resetLogFailureThrottle();
    spy = vi.spyOn(console, 'error').mockImplementation(() => {});
  });
  afterEach(() => spy.mockRestore());

  it('writes one structured stderr line and still inserts into app_log', async () => {
    const err = Object.assign(new Error('bad'), { digest: 'd1' });
    await onRequestError(err, { path: '/en/?q=1', method: 'GET' }, { routePath: '/[locale]', routeType: 'render' });
    expect(spy).toHaveBeenCalledTimes(1);
    const line = JSON.parse(String(spy.mock.calls[0][0]));
    expect(line).toMatchObject({ event: 'render_error', path: '/en/', digest: 'd1', routePath: '/[locale]' });
    expect(execute).toHaveBeenCalledTimes(1);
  });

  it('never throws, even if console.error throws', async () => {
    spy.mockImplementation(() => { throw new Error('stderr closed'); });
    execute.mockRejectedValue(new Error('relation "app_log" does not exist'));
    await expect(onRequestError(new Error('x'), { path: '/en/' }, {})).resolves.toBeUndefined();
  });
});

describe('logEvent failure reporting', () => {
  let spy: ReturnType<typeof vi.spyOn>;
  beforeEach(() => {
    execute.mockReset();
    resetLogFailureThrottle();
    spy = vi.spyOn(console, 'error').mockImplementation(() => {});
  });
  afterEach(() => { spy.mockRestore(); vi.useRealTimers(); });

  it('reports why the insert failed — name, SQLSTATE, message — never the row', async () => {
    execute.mockRejectedValue(Object.assign(new Error('relation "app_log" does not exist'), { name: 'DatabaseError', code: '42P01' }));
    await expect(logEvent({ event: 'render_error', path: '/en/?token=abc', msg: 'secret-ish message', stack: 'S' })).resolves.toBeUndefined();
    expect(spy).toHaveBeenCalledTimes(1);
    const out = String(spy.mock.calls[0][0]);
    expect(out).toBe('[app_log] insert failed: DatabaseError [42P01]: relation "app_log" does not exist');
    expect(out).not.toMatch(/token|secret-ish|\/en\//);
  });

  it('drops a message that carries the query text', async () => {
    execute.mockRejectedValue(new Error('Failed query: INSERT INTO app_log (...) params: error,render_error,/en/'));
    await logEvent({ event: 'e' });
    expect(String(spy.mock.calls[0][0])).toBe('[app_log] insert failed: Error: (message omitted: contains query text)');
  });

  it('is throttled: at most one line per window, then again after it', async () => {
    vi.useFakeTimers();
    execute.mockRejectedValue(new Error('down'));
    for (let i = 0; i < 50; i++) await logEvent({ event: 'e' });
    expect(spy).toHaveBeenCalledTimes(1);
    vi.advanceTimersByTime(LOG_FAILURE_THROTTLE_MS + 1);
    await logEvent({ event: 'e' });
    expect(spy).toHaveBeenCalledTimes(2);
  });

  it('a successful insert logs nothing', async () => {
    execute.mockResolvedValue(undefined);
    await logEvent({ event: 'e' });
    expect(spy).not.toHaveBeenCalled();
  });
});
