import { describe, it, expect, beforeAll } from 'vitest';
import { execFileSync } from 'node:child_process';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { renderToStaticMarkup } from 'react-dom/server';
import LocalBusinessSchema from '@/components/structured-data/LocalBusinessSchema';
import { COMPANY_STATS } from '@/lib/company-config';
import { TEST_A_KEYS, isTestAPath, TEST_A_FROZEN_FACTS, withTestAFrozenFacts } from '@/lib/seo/test-a';
import { PATHNAME_HEADER } from '@/lib/seo/pathname-header';
import { LLMS_FULL_EXCLUDED_BLOG_SLUGS } from '@/app/llms-full.txt/route';
import { BLOG_SLUGS_REDIRECTED_TO_GUIDES } from '@/lib/seo/blog-guide-redirects';
import type { Company, ServiceArea, SocialLink } from '@/lib/types';

// Site-wide fact corrections, batch 2 (request final_v4, 2026-12-08).

const ROOT = process.cwd();
const LOCALES = ['en', 'zh', 'zh-Hant', 'ja', 'ko', 'es', 'fr', 'vi', 'tl', 'pa', 'fa', 'ru', 'hi', 'ar'];

describe('company facts', () => {
  it('A1/A2: 900+ projects, founded 2021', () => {
    expect(COMPANY_STATS.projectsCompleted).toBe('900+');
    expect(COMPANY_STATS.companyFoundingYear).toBe(2021);
  });
});

describe('TEST A pages keep the old facts', () => {
  it('freezes exactly the two values the 14 pages showed', () => {
    expect(TEST_A_FROZEN_FACTS).toEqual({ projectsCompleted: '700+', companyFoundingYear: 2020 });
  });

  it.each(TEST_A_KEYS)('/%s/ is recognised by path (with and without slashes)', (key) => {
    expect(isTestAPath(`/${key}/`)).toBe(true);
    expect(isTestAPath(`/${key}`)).toBe(true);
  });

  it.each([
    '/en/services/kitchen/vancouver/', '/zh/services/kitchen/richmond/', '/en/services/kitchen/',
    '/en/', '/en/areas/burnaby/', '/en/services/kitchen/richmond/extra/', '', null, undefined,
  ])('%s is not a TEST A page', (p) => {
    expect(isTestAPath(p as string)).toBe(false);
  });

  it('swaps the two facts in place: same keys, same order, nothing else touched', () => {
    const c = { name: 'Reno Stars', yearsExperience: '20', foundingYear: 2021, teamSize: 17, projectsCompleted: '900+', liabilityCoverage: '$5M' };
    const f = withTestAFrozenFacts(c);
    expect(Object.keys(f)).toEqual(Object.keys(c));
    expect(JSON.stringify(f)).toBe(JSON.stringify({ ...c, foundingYear: 2020, projectsCompleted: '700+' }));
    expect(c.projectsCompleted).toBe('900+');
  });

});

// Review S8: request-level check of the chain the TEST A freeze depends on —
// proxy() → header Next forwards to the app → isTestAPath() in the layout.
// The real proxy and the real next-intl middleware run in a child `tsx` process
// (tests/fixtures/proxy-forwarded-headers.mts); see that file for why.
describe('proxy forwards the real pathname to the app (review S8)', () => {
  type Forwarded = { path: string; forged: string | null; status: number; override: string[]; forwarded: string | null };
  const TA = '/en/services/kitchen/richmond/';
  const OTHER = '/en/services/kitchen/vancouver/';
  let rows: Forwarded[] = [];

  beforeAll(() => {
    const cases = [{ path: TA }, { path: TA, forged: '/en/services/kitchen/vancouver/' }, { path: OTHER, forged: TA }, { path: OTHER }];
    const out = execFileSync('npx', ['tsx', 'tests/fixtures/proxy-forwarded-headers.mts', JSON.stringify(cases)], {
      cwd: ROOT,
      encoding: 'utf8',
    });
    rows = JSON.parse(out) as Forwarded[];
  }, 120_000);

  it('(a) forwards x-reno-pathname = the request path, via the override-headers list', () => {
    const r = rows[0];
    expect(PATHNAME_HEADER).toBe('x-reno-pathname');
    expect(r.status).toBe(200);
    expect(r.override).toContain(PATHNAME_HEADER);
    expect(r.forwarded).toBe(TA);
    expect(isTestAPath(r.forwarded)).toBe(true); // layout → frozen 700+ / 2020
  });

  it('(b) a client-sent x-reno-pathname is overwritten with the real path', () => {
    expect(rows[1].forwarded).toBe(TA); // forged non-TEST-A value replaced
    expect(isTestAPath(rows[1].forwarded)).toBe(true);
    expect(rows[2].forwarded).toBe(OTHER); // forged TEST A value cannot freeze a normal page
    expect(isTestAPath(rows[2].forwarded)).toBe(false);
  });

  it('(c) a non-TEST-A path forwards itself and is not frozen', () => {
    expect(rows[3].forwarded).toBe(OTHER);
    expect(isTestAPath(rows[3].forwarded)).toBe(false);
  });
});

describe('LocalBusinessSchema foundingDate', () => {
  const company = { name: 'Reno Stars', phone: '778-960-7999', email: 'info@reno-stars.com', address: '21300 Gordon Way, Unit 188, Richmond, BC V6W 1M2', liabilityCoverage: '$5M', geo: { latitude: 49.1, longitude: -123.1 } } as unknown as Company;
  const socialLinks: SocialLink[] = [];
  const areas: ServiceArea[] = [];
  const render = (extra: { foundingYear?: number } = {}) =>
    renderToStaticMarkup(<LocalBusinessSchema company={company} socialLinks={socialLinks} areas={areas} {...extra} />);

  it('defaults to 2021', () => {
    expect(render()).toContain('"foundingDate":"2021"');
  });
  it('the layout can pass the frozen TEST A year', () => {
    expect(render({ foundingYear: TEST_A_FROZEN_FACTS.companyFoundingYear })).toContain('"foundingDate":"2020"');
  });
});

describe('llms-full (5.2)', () => {
  it('drops every blog post that 308-redirects to a cost guide (5.2 + review S7)', () => {
    expect([...LLMS_FULL_EXCLUDED_BLOG_SLUGS].sort()).toEqual([...BLOG_SLUGS_REDIRECTED_TO_GUIDES].sort());
    expect(LLMS_FULL_EXCLUDED_BLOG_SLUGS.size).toBe(7);
    expect(LLMS_FULL_EXCLUDED_BLOG_SLUGS.has('renovation-cost-vancouver-2026-complete-guide')).toBe(true);
  });
});

const msg = (locale: string, file: string, path: string): string => {
  let o: unknown = JSON.parse(readFileSync(join(ROOT, 'messages', locale, `${file}.json`), 'utf8'));
  for (const p of path.split('.')) o = (o as Record<string, unknown>)[p];
  return o as string;
};

describe('messages (3.1–3.3), all 14 languages', () => {
  it.each(LOCALES)('%s: /projects/ title + description say 900, not 100', (l) => {
    for (const k of ['metadata.projects.title', 'metadata.projects.description']) {
      const v = msg(l, 'metadata', k);
      expect(v).toMatch(/900|۹۰۰/);
      expect(v).not.toMatch(/100|۱۰۰/);
    }
  });

  it.each(LOCALES)('%s: price-data sentences carry no project count (C6, C8, C9a, C9c, C9d)', (l) => {
    const vals = [
      msg(l, 'metadata', 'metadata.design.description'),
      msg(l, 'metadata', 'metadata.guides.description'),
      msg(l, 'costGuidesSection', 'costGuidesSection.subtitle'),
      msg(l, 'guides/index', 'index.intro'),
      msg(l, 'guides/index', 'index.faqs.q1.answer'),
      msg(l, 'guides/index', 'index.hero.subtitle'),
    ];
    for (const v of vals) {
      expect(v).not.toMatch(/(?<![\d$,.])(100|900)\+?(?![\d,])|[۱۹]۰۰/);
    }
  });

  it.each(LOCALES)('%s: founding year 2021, project total 900 (C2, C3, C4, C7)', (l) => {
    for (const v of [msg(l, 'aboutPage', 'aboutPage.journey.context'), msg(l, 'nearMe', 'nearMe.hero.eyebrow')]) {
      expect(v).toMatch(/2021|۲۰۲۱/);
      expect(v).not.toMatch(/2020|۲۰۲۰/);
    }
    expect(msg(l, 'serviceBenefits', 'serviceBenefits.projectsDone')).toMatch(/900|۹۰۰/);
    expect(msg(l, 'metadata', 'metadata.about.description')).toMatch(/900|۹۰۰/);
  });

  it('the features stat label is the project label, not the 5-star-reviews title (2.2)', () => {
    const src = readFileSync(join(ROOT, 'components/pages/FeaturesPage.tsx'), 'utf8');
    expect(src).toContain("value: company.projectsCompleted, label: tStats('projectsCompleted')");
    expect(msg('en', 'stats', 'stats.projectsCompleted')).toBe('Projects Completed');
  });
});

// ---- DB scripts: static checks (the live behaviour is in fact-fixes-batch2.db.test.ts) ----

/** Read the (old, new) pairs of every exact-replace edit row from a generated script. */
function exactEdits(sql: string): Array<{ tag: string; a: string; b: string }> {
  const lit = "'((?:[^']|'')*)'";
  const row = new RegExp(`^\\s+\\(\\d+, ${lit}, ${lit}, ${lit}, 'x', ${lit}, ${lit},`, 'gm');
  const un = (s: string) => s.replace(/''/g, "'");
  return [...sql.matchAll(row)].map((m) => ({ tag: un(m[1]), a: un(m[4]), b: un(m[5]) }));
}

const MIG = join(ROOT, 'scripts', 'migrations');
const forward = readdirSync(MIG).filter((f) => f.startsWith('2026-12-08-fact-fixes-') && !f.includes('rollback'));

describe('DB scripts', () => {
  it('ship as 6 forward + 6 rollback files (parts 1, 2, 3, 5, 6, 6b — X4 lives in part 3 since v4)', () => {
    const all = readdirSync(MIG).filter((f) => f.startsWith('2026-12-08-fact-fixes-'));
    expect(forward).toHaveLength(6);
    expect(all).toHaveLength(12);
    expect(forward).toContain('2026-12-08-fact-fixes-6b-blog-footnotes-unpublished.sql');
    expect(forward.some((f) => f.includes('-4-'))).toBe(false);
  });

  it('X4 runs in the same transaction as, and after, the N21/N22 rewrite it is anchored on (v4)', () => {
    const edits = exactEdits(readFileSync(join(MIG, '2026-12-08-fact-fixes-3-blog-counts.sql'), 'utf8'));
    const tags = edits.map((e) => e.tag);
    expect(tags.slice(-2)).toEqual(['X4', 'X4']);
    const x4 = edits.filter((e) => e.tag === 'X4');
    const n21 = edits.find((e) => e.tag === 'N21')!;
    const n22 = edits.find((e) => e.tag === 'N22')!;
    // each X4 anchor is text that only exists AFTER part 3's N21/N22 replacement
    expect(n21.b).toContain(x4[0].b);
    expect(n21.a).not.toContain(x4[0].b);
    expect(n22.b).toContain(x4[1].b);
    expect(n22.a).not.toContain(x4[1].b);
    expect(tags.indexOf('X4')).toBeGreaterThan(tags.indexOf('N22'));
  });

  it.each(forward.filter((f) => !f.includes('-1-') && !f.includes('-6-') && !f.includes('-6b-')))('%s: no new price, no new count', (f) => {
    const edits = exactEdits(readFileSync(join(MIG, f), 'utf8'));
    expect(edits.length).toBeGreaterThan(0);
    for (const { tag, a, b } of edits) {
      const dollars = (s: string) => (s.match(/\$/g) ?? []).length;
      expect(dollars(b), tag).toBeLessThanOrEqual(dollars(a));
      expect(b, tag).not.toMatch(/\d+\s*[Kk]\b/);
      // the only numbers a replacement may introduce are 900 / 2021
      const nums = (s: string) => (s.match(/\d+/g) ?? []).filter((n) => !a.includes(n));
      for (const n of nums(b)) expect(['900', '2021'], `${tag}: ${b}`).toContain(n);
    }
  });

  it('renovation-cost-per-square-foot titles stay within 60 characters (4.2.2 B)', () => {
    const edits = exactEdits(readFileSync(join(MIG, '2026-12-08-fact-fixes-3-blog-counts.sql'), 'utf8'));
    const en = edits.find((e) => e.tag === 'N37-40')!;
    const zh = edits.find((e) => e.tag === 'N41-42')!;
    expect(en.b).toBe('Renovation Cost Per Square Foot in Vancouver (2026 Data)');
    expect([...en.b].length).toBe(56);
    expect([...zh.b].length).toBe(21);
  });

  it('every rollback is the exact mirror of its forward script', () => {
    for (const f of forward) {
      const fw = exactEdits(readFileSync(join(MIG, f), 'utf8'));
      const rb = exactEdits(readFileSync(join(MIG, f.replace('.sql', '-rollback.sql')), 'utf8'));
      expect(rb.map(({ tag, a, b }) => ({ tag, a: b, b: a })).reverse()).toEqual(fw);
    }
  });
});
