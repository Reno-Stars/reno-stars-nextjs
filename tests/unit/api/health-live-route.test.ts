import { describe, it, expect, vi, afterEach } from 'vitest';

afterEach(() => { vi.resetModules(); vi.doUnmock('@/lib/event-loop-lag'); });

async function getWithLag(immediate: number, recent: number) {
  vi.doMock('@/lib/event-loop-lag', () => ({
    startLagSampler: () => {},
    immediateLagMs: async () => immediate,
    recentMaxLagMs: () => recent,
  }));
  const { GET } = await import('@/app/api/health/live/route');
  return GET();
}

describe('/api/health/live', () => {
  it('200 with no-store + noindex when the loop is responsive', async () => {
    const res = await getWithLag(3, 40);
    expect(res.status).toBe(200);
    expect(res.headers.get('cache-control')).toBe('no-store');
    expect(res.headers.get('x-robots-tag')).toContain('noindex');
    expect(await res.json()).toEqual({ status: 'ok', lagMs: 40, limitMs: 1500 });
  });

  it('503 when the in-request setImmediate lag passes 1500 ms', async () => {
    const res = await getWithLag(1600, 0);
    expect(res.status).toBe(503);
    expect(res.headers.get('cache-control')).toBe('no-store');
    expect((await res.json()).status).toBe('lagging');
  });

  it('503 when the sampler saw a stall in the last window', async () => {
    const res = await getWithLag(1, 2400);
    expect(res.status).toBe(503);
  });

  it('exactly 1500 ms is still 200', async () => {
    expect((await getWithLag(1500, 0)).status).toBe(200);
  });

  it('never imports the database', async () => {
    const src = (await import('node:fs')).readFileSync('app/api/health/live/route.ts', 'utf8')
      + (await import('node:fs')).readFileSync('lib/event-loop-lag.ts', 'utf8');
    expect(src).not.toMatch(/@\/lib\/db|drizzle|from 'pg'/);
  });
});

describe('event-loop-lag sampler', () => {
  it('records timer drift caused by a blocked loop', async () => {
    vi.useRealTimers();
    const lag = await import('@/lib/event-loop-lag');
    lag.resetLagSamplerForTests();
    lag.startLagSampler();
    await new Promise((r) => setTimeout(r, 300));
    const until = Date.now() + 700;
    while (Date.now() < until) { /* block the loop */ }
    await new Promise((r) => setTimeout(r, 400));
    expect(lag.recentMaxLagMs()).toBeGreaterThan(300);
    expect(await lag.immediateLagMs()).toBeLessThan(200);
  });
});
