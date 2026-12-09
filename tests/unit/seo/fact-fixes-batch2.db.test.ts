import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { execFileSync } from 'node:child_process';
import { Client } from 'pg';

/**
 * Guard behaviour of the 2026-12-08 fact-fix scripts against a THROWAWAY
 * Postgres that holds a copy of blog_posts / service_areas / services /
 * service_benefits (e.g. restored from the 2026-08-12 snapshot).
 *
 *   FACT_FIX_PG_URL=postgresql://…/throwaway pnpm vitest run tests/unit/seo/fact-fixes-batch2.db.test.ts
 *
 * Skipped when the variable is absent (CI). NEVER point it at production:
 * the test applies and rolls back the scripts for real.
 *
 * Covers the parts whose rows exist in that snapshot (1, 2, 6, 6b). Parts 3-5
 * target posts published after 2026-08-12 and were exercised on synthetic rows
 * built from the request's sentences (see the PR description).
 *
 * v4 (2026-12-08, DI-78): parts 6 / 6b now match the HTML footnote production
 * stores (<a href="/en/about/">About Reno Stars</a> — … 2019). The 2026-08-12
 * snapshot holds the older markdown form, so against THAT copy parts 6 / 6b now
 * abort "old text not found" by design. Point this test at a copy restored from
 * a current production export (pr421_db/prod_export_2026-12-08 shape) instead;
 * the offline chained precheck in the PR description is the v4 evidence.
 */
const URL = process.env.FACT_FIX_PG_URL;
const MIG = join(process.cwd(), 'scripts', 'migrations');
const PARTS = ['1-service-areas', '2-blog-local', '6-blog-footnotes', '6b-blog-footnotes-unpublished'];
const file = (p: string, rollback = false) =>
  readFileSync(join(MIG, `2026-12-08-fact-fixes-${p}${rollback ? '-rollback' : ''}.sql`), 'utf8');

const SNAPSHOT = `SELECT
  (SELECT md5(string_agg(b::text, '|' ORDER BY id)) FROM blog_posts b) ||
  (SELECT md5(string_agg(a::text, '|' ORDER BY id)) FROM service_areas a) ||
  (SELECT md5(string_agg(x::text, '|' ORDER BY id)) FROM service_benefits x) AS h`;

describe.skipIf(!URL)('fact-fix scripts on a throwaway copy', () => {
  const db = new Client({ connectionString: URL });
  let before = '';
  const hash = async () => (await db.query(SNAPSHOT)).rows[0].h as string;
  /** Run one script the way db-query does: one transaction, committed or rolled back. */
  const run = async (sql: string, commit: boolean) => {
    await db.query('BEGIN');
    try {
      await db.query(sql);
      await db.query(commit ? 'COMMIT' : 'ROLLBACK');
    } catch (err) {
      await db.query('ROLLBACK');
      throw err;
    }
  };

  beforeAll(async () => {
    await db.connect();
    before = await hash();
  }, 60_000);
  afterAll(async () => {
    await db.end();
  });

  it('dry-run changes nothing', async () => {
    for (const p of PARTS) await run(file(p), false);
    expect(await hash()).toBe(before);
  }, 600_000);

  it('apply succeeds, re-apply is refused, rollback restores every byte, re-rollback is refused', async () => {
    for (const p of PARTS) await run(file(p), true);
    const applied = await hash();
    expect(applied).not.toBe(before);

    for (const p of PARTS) await expect(run(file(p), true)).rejects.toThrow(/not found|exactly once|pre-image/);
    expect(await hash()).toBe(applied);

    for (const p of [...PARTS].reverse()) await run(file(p, true), true);
    expect(await hash()).toBe(before);

    for (const p of PARTS) await expect(run(file(p, true), true)).rejects.toThrow(/not found|exactly once|pre-image/);
    expect(await hash()).toBe(before);
  }, 900_000);
});

// Review M1: `pnpm db:query` must echo RAISE NOTICE lines, or a --dry-run of the
// fact-fix scripts shows none of the per-hit context the deploy steps rely on.
describe.skipIf(!URL)('db-query prints NOTICE lines (review M1)', () => {
  it('echoes RAISE NOTICE from a DO block on --dry-run, and the dry-run changes nothing', () => {
    const dir = mkdtempSync(join(tmpdir(), 'ff-m1-'));
    try {
      const f = join(dir, 'notice.sql');
      writeFileSync(f, "DO $$ BEGIN RAISE NOTICE 'm1-notice-check % %', 'hit', 42; END $$;\n");
      const out = execFileSync('npx', ['tsx', 'scripts/db-query.ts', '-f', f, '--dry-run'], {
        env: { ...process.env, DATABASE_URL: URL },
        encoding: 'utf8',
      });
      expect(out).toContain('NOTICE m1-notice-check hit 42');
      expect(out).toMatch(/DRY RUN .* rolled back/);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  }, 120_000);
});
