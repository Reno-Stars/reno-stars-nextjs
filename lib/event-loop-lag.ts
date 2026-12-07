/**
 * Event-loop lag for the liveness endpoint (/api/health/live, task 185).
 *
 * Two readings, the larger wins:
 *  - `immediateLagMs()`: how long a setImmediate queued by the caller waits
 *    for the loop to come round. This is the lag the health request itself
 *    sees once it is running.
 *  - a background sampler that schedules a timer every SAMPLE_MS and records
 *    how late it fired. A request that was queued behind a long synchronous
 *    render only starts AFTER the stall, so its own setImmediate can look
 *    fast; the sampler remembers the stall for WINDOW_SAMPLES ticks.
 *
 * The sampler starts the first time it is used, and its timer is unref'd so it
 * never keeps the process alive. No I/O, no database.
 */
const SAMPLE_MS = 250;
const WINDOW_SAMPLES = 8; // ~2 s of history

const recent: number[] = [];
let started = false;

function tick(expectedAt: number): void {
  const now = performance.now();
  recent.push(Math.max(0, now - expectedAt));
  if (recent.length > WINDOW_SAMPLES) recent.shift();
  schedule();
}

function schedule(): void {
  const expectedAt = performance.now() + SAMPLE_MS;
  // setTimeout then setImmediate: the immediate fires on the next check phase,
  // so the drift includes any work that held the loop after the timer was due.
  setTimeout(() => setImmediate(() => tick(expectedAt)), SAMPLE_MS).unref();
}

export function startLagSampler(): void {
  if (started) return;
  started = true;
  schedule();
}

/** Largest timer drift recorded over the last ~2 s (0 before the first tick). */
export function recentMaxLagMs(): number {
  return recent.length ? Math.max(...recent) : 0;
}

/** Time a setImmediate queued now waits before it runs. */
export function immediateLagMs(): Promise<number> {
  const t0 = performance.now();
  return new Promise((resolve) => setImmediate(() => resolve(performance.now() - t0)));
}

/** Test hook: forget sampler history. */
export function resetLagSamplerForTests(): void {
  recent.length = 0;
}
