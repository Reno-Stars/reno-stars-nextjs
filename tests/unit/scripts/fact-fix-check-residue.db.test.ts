import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { execFileSync } from 'node:child_process';
import { Client } from 'pg';

/**
 * Review N1 (PR #421 re-review): the residue scan must report sentence-initial and
 * all-caps old claims. It used `~` (case-sensitive), so "Since 2019 …", "Over 100
 * projects", "Founded in 2020" were silently missed; it now uses `~*`.
 *
 * Runs the check exactly as its header says to — `psql -v ON_ERROR_STOP=1 -f <file>`
 * (review N2: never through db:query) — against a THROWAWAY Postgres with the repo's
 * schema (`DATABASE_URL=<throwaway> npx drizzle-kit push`):
 *
 *   FACT_FIX_PG_URL=postgresql://…/throwaway pnpm vitest run tests/unit/scripts/fact-fix-check-residue.db.test.ts
 *
 * Skipped without FACT_FIX_PG_URL (CI). NEVER point it at production: it inserts and
 * then deletes its own fixture rows in `partners`.
 */
const URL = process.env.FACT_FIX_PG_URL;
const FILE = join(process.cwd(), 'scripts', 'checks', '2026-12-08-fact-fixes-check-residue.sql');

/** Captain's sample, one claim per row so the reported keys say which claim hit. */
const ROWS: Array<[string, string]> = [
  ['00000000-0000-4000-8000-0000000000a1', 'Founded in 2020.'],
  ['00000000-0000-4000-8000-0000000000a2', 'Since 2019 we serve.'],
  ['00000000-0000-4000-8000-0000000000a3', 'Over 100 projects.'],
  ['00000000-0000-4000-8000-0000000000a4', 'More than 200 jobs.'],
  ['00000000-0000-4000-8000-0000000000a5', 'OVER 100 PROJECTS'],
  ['00000000-0000-4000-8000-0000000000a6', 'Founded in 2020. Since 2019 we serve. Over 100 projects. More than 200 jobs.'],
];
const ids = (...n: number[]) => n.map((i) => ROWS[i - 1][0]);

/** Every scanned table's content, hashed — the scan must not change a byte. */
const HASH = `SELECT md5(string_agg(t, '|' ORDER BY t)) AS h FROM (
  SELECT 'partners:' || md5(coalesce(string_agg(p::text, '|' ORDER BY p.id), '')) AS t FROM partners p
  UNION ALL SELECT 'blog_posts:' || md5(coalesce(string_agg(b::text, '|' ORDER BY b.id), '')) FROM blog_posts b
  UNION ALL SELECT 'projects:' || md5(coalesce(string_agg(x::text, '|' ORDER BY x.id), '')) FROM projects x
  UNION ALL SELECT 'faqs:' || md5(coalesce(string_agg(f::text, '|' ORDER BY f.id), '')) FROM faqs f
) s`;

type Hit = { table: string; column: string; kind: string; hits: number; keys: string[] };

function scan(sqlFile: string): Hit[] {
  const out = execFileSync('psql', [URL!, '-X', '-q', '-v', 'ON_ERROR_STOP=1', '-At', '-F', '\t', '-f', sqlFile], {
    encoding: 'utf8',
  });
  return out
    .split('\n')
    .filter((l) => l.includes('\t'))
    .map((l) => {
      const [table, column, kind, hits, keys] = l.split('\t');
      return { table, column, kind, hits: Number(hits), keys: (keys ?? '').split(', ').filter(Boolean) };
    });
}

describe.skipIf(!URL)('residue scan is case-insensitive (review N1)', () => {
  const db = new Client({ connectionString: URL });
  const dir = mkdtempSync(join(tmpdir(), 'ff-n1-'));

  beforeAll(async () => {
    await db.connect();
    for (const [id, text] of ROWS) {
      await db.query(
        `INSERT INTO partners (id, name_en, name_zh, logo_url) VALUES ($1, $2, 'n1-fixture', 'n1-fixture')`,
        [id, text],
      );
    }
  }, 60_000);
  afterAll(async () => {
    await db.query(`DELETE FROM partners WHERE name_zh = 'n1-fixture'`);
    await db.end();
    rmSync(dir, { recursive: true, force: true });
  });

  it('reports every sentence-initial and all-caps variant, and changes nothing', async () => {
    const before = (await db.query(HASH)).rows[0].h;
    const hits = scan(FILE).filter((h) => h.table === 'partners' && h.column === 'name_en');
    expect((await db.query(HASH)).rows[0].h).toBe(before);

    const byKind = Object.fromEntries(hits.map((h) => [h.kind, h]));
    process.stdout.write(`N1 scan output (partners.name_en): ${JSON.stringify(hits)}\n`);
    expect(byKind.project_count?.hits).toBe(4);
    expect([...byKind.project_count.keys].sort()).toEqual(ids(3, 4, 5, 6).sort());
    expect(byKind.since_or_founded_year?.hits).toBe(3);
    expect([...byKind.since_or_founded_year.keys].sort()).toEqual(ids(1, 2, 6).sort());
  }, 120_000);

  it('the old case-sensitive `~` form misses all of them (the defect N1 fixes)', () => {
    const sql = readFileSync(FILE, 'utf8');
    expect(sql).toContain('%4$I::text ~* %5$L');
    const old = join(dir, 'residue-case-sensitive.sql');
    writeFileSync(old, sql.replace('%4$I::text ~* %5$L', '%4$I::text ~ %5$L'));
    const hits = scan(old).filter((h) => h.table === 'partners' && h.column === 'name_en');
    expect(hits).toEqual([]);
  }, 120_000);
});
