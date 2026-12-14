import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { sql } from 'drizzle-orm';
import { PgDialect } from 'drizzle-orm/pg-core';
import { SERVICE_LIST_ORDER } from '@/lib/db/queries/services';

const SRC = readFileSync(join(process.cwd(), 'lib/db/queries/services.ts'), 'utf8');

describe('service list order (display_order ties must not depend on physical row order)', () => {
  it('orders by display_order, then created_at, then id — all ascending', () => {
    const { sql: text } = new PgDialect().sqlToQuery(sql.join(SERVICE_LIST_ORDER, sql`, `));
    expect(text).toBe('"services"."display_order" asc, "services"."created_at" asc, "services"."id" asc');
  });

  it('both service list queries (public + admin) use SERVICE_LIST_ORDER', () => {
    expect(SRC.match(/\.orderBy\(\.\.\.SERVICE_LIST_ORDER\)/g)).toHaveLength(2);
    expect(SRC).not.toMatch(/orderBy\(asc\(servicesTable\.displayOrder\)\)/);
  });

  it('resolves the basement/commercial tie (both display_order 6) to commercial first', () => {
    // Mirrors the SQL ORDER BY on the two rows as they exist in the snapshot DB.
    const rows = [
      { slug: 'basement', displayOrder: 6, createdAt: new Date('2026-03-30T03:59:48.260Z'), id: '8939ac5d-59a3-46a1-bcb7-c9f059f855f0' },
      { slug: 'commercial', displayOrder: 6, createdAt: new Date('2026-02-04T07:05:21.547Z'), id: 'cc1effef-49f0-417b-9751-b95c99636f68' },
    ];
    const sorted = [...rows].sort(
      (a, b) => a.displayOrder - b.displayOrder || +a.createdAt - +b.createdAt || a.id.localeCompare(b.id),
    );
    expect(sorted.map((r) => r.slug)).toEqual(['commercial', 'basement']);
  });
});
