import { describe, it, expect } from 'vitest';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { stripSqlNoise } from '@/scripts/lib/migration-safety';

/**
 * scripts/checks/*.sql are handed to whoever holds production access (review S9/S10:
 * trigger check + residue scan for the 2026-12-08 fact fixes). They must be strictly
 * read-only: SELECTs inside a READ ONLY transaction that is rolled back, and never in
 * scripts/migrations/ where an applier would pick them up.
 */
const DIR = join(process.cwd(), 'scripts', 'checks');
const files = readdirSync(DIR).filter((f) => f.endsWith('.sql'));
const WRITE = /\b(INSERT|UPDATE|DELETE|MERGE|UPSERT|DROP|ALTER|TRUNCATE|CREATE|GRANT|REVOKE|COPY|COMMIT|VACUUM|REINDEX|CLUSTER|REFRESH|CALL|DO)\b/i;

describe('scripts/checks are read-only', () => {
  it('has the two fact-fix check files', () => {
    expect(files).toEqual(
      expect.arrayContaining([
        '2026-12-08-fact-fixes-check-triggers.sql',
        '2026-12-08-fact-fixes-check-residue.sql',
      ]),
    );
  });

  it.each(files)('%s: no write / DDL keyword outside comments and string literals', (f) => {
    const sql = stripSqlNoise(readFileSync(join(DIR, f), 'utf8'));
    expect(sql.match(WRITE)?.[0] ?? null).toBeNull();
  });

  it.each(files)('%s: opens BEGIN READ ONLY and ends with ROLLBACK', (f) => {
    const stmts = stripSqlNoise(readFileSync(join(DIR, f), 'utf8'))
      .split(';')
      .map((s) => s.trim().replace(/\s+/g, ' ').toUpperCase())
      .filter(Boolean);
    expect(stmts[0]).toBe('BEGIN READ ONLY');
    expect(stmts.at(-1)).toBe('ROLLBACK');
    for (const s of stmts.slice(1, -1)) expect(s.startsWith('SELECT') || s.startsWith('WITH')).toBe(true);
  });

  it('none of them sits in scripts/migrations/', () => {
    const mig = readdirSync(join(process.cwd(), 'scripts', 'migrations'));
    expect(mig.some((f) => f.includes('-check-'))).toBe(false);
  });
});
