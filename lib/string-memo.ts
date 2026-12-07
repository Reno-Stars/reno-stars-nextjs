/**
 * Bounded per-process memo for a PURE string -> T transform (task 185).
 *
 * The DI-15 price filters run a long list of large Unicode regexes over the
 * same DB rows and message catalog on every request (pages are force-dynamic,
 * so nothing upstream caches the filtered result). Their output depends only
 * on the input text, so remembering it returns byte-identical results without
 * re-running the regexes.
 *
 * Bounded by characters held (keys plus changed outputs): when the next entry
 * would pass `maxChars`, the whole memo is dropped and refills from live
 * traffic. Content edits need no invalidation — the key is the text itself.
 */
export interface StringMemo<T> {
  (input: string): T;
  /** Characters currently held (for tests / diagnostics). */
  readonly size: () => number;
}

export function createStringMemo<T>(fn: (input: string) => T, maxChars: number): StringMemo<T> {
  const memo = new Map<string, T>();
  let chars = 0;
  const run = (input: string): T => {
    if (!input) return fn(input);
    if (memo.has(input)) return memo.get(input) as T;
    const out = fn(input);
    const cost = input.length + (typeof out === 'string' && out !== input ? out.length : 0);
    if (cost > maxChars) return out;
    if (chars + cost > maxChars) {
      memo.clear();
      chars = 0;
    }
    memo.set(input, out);
    chars += cost;
    return out;
  };
  return Object.assign(run, { size: () => chars });
}
