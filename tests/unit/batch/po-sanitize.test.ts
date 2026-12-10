import { describe, it, expect } from 'vitest';
import {
  stripPoTokens,
  extractPoNumber,
  normalisePoNumber,
  resolvePoNumber,
  collectPoTokens,
  sanitizeSlug,
  sanitizeProjectDescription,
  sanitizeSiteDescription,
  buildPairAltTexts,
  PROJECT_PO_PLAN,
  SITE_PO_PLAN,
} from '@/lib/batch/po-sanitize';
import { ensureUniqueSlug } from '@/lib/utils';
import type { ProjectDescription, SiteDescription } from '@/lib/ai/content-optimizer';

const known = { knownTokens: ['26-76'] };

describe('stripPoTokens — production failure 26-76 (2026-12-10)', () => {
  it('title', () => {
    expect(stripPoTokens('Bathroom Renovation Project 26-76', 'title')).toBe('Bathroom Renovation Project');
  });
  it('slug', () => {
    expect(stripPoTokens('bathroom-renovation-26-76', 'slug')).toBe('bathroom-renovation');
  });
  it('alt text', () => {
    expect(stripPoTokens('Bathroom Renovation Project 26-76 - Before 1', 'title')).toBe(
      'Bathroom Renovation Project - Before 1',
    );
  });
  it('zh titles', () => {
    expect(stripPoTokens('浴室翻新项目 26-76', 'title')).toBe('浴室翻新项目');
    expect(stripPoTokens('PO编号：PO-8171 厨房翻新', 'title')).toBe('厨房翻新');
    expect(stripPoTokens('26-76 厨房翻新', 'title')).toBe('厨房翻新');
    expect(stripPoTokens('PO 26-76 厨房翻新', 'title')).toBe('厨房翻新');
    expect(stripPoTokens('浴室翻新项目26-76', 'title')).toBe('浴室翻新项目');
  });
  it('en/zh meta titles', () => {
    expect(stripPoTokens('Bathroom Renovation 26-76 | Reno Stars', 'title')).toBe('Bathroom Renovation | Reno Stars');
    expect(stripPoTokens('Bathroom Renovation – 26-76 | Reno Stars', 'title')).toBe('Bathroom Renovation | Reno Stars');
    expect(stripPoTokens('浴室翻新 26-76 | Reno Stars', 'title')).toBe('浴室翻新 | Reno Stars');
  });
  it('en/zh meta descriptions and description text (known token)', () => {
    expect(stripPoTokens('Modern bathroom renovation 26-76 in Burnaby.', 'text', known)).toBe(
      'Modern bathroom renovation in Burnaby.',
    );
    expect(stripPoTokens('Project 26-76 transformed a dated bathroom.', 'text', known)).toBe(
      'Project transformed a dated bathroom.',
    );
    expect(stripPoTokens('本项目（26-76）完成了浴室翻新。', 'text', known)).toBe('本项目完成了浴室翻新。');
    expect(stripPoTokens('浴室翻新项目 26-76，焕然一新。', 'text', known)).toBe('浴室翻新项目，焕然一新。');
  });
});

describe('stripPoTokens — PO-labelled forms', () => {
  const cases: [string, string][] = [
    ['PO 26-76 Kitchen', 'Kitchen'],
    ['Kitchen PO#1234', 'Kitchen'],
    ['Kitchen PO #1234', 'Kitchen'],
    ['Kitchen Renovation – PO-8171', 'Kitchen Renovation'],
    ['PO 8171 Kitchen Renovation', 'Kitchen Renovation'],
    ['Kitchen (PO: 8171)', 'Kitchen'],
    ['Kitchen P.O. 1234', 'Kitchen'],
    ['Kitchen — PO Number: PO-8171', 'Kitchen'], // admin notesExample wording
    ['Kitchen Po No. 1234', 'Kitchen'],
    ['Kitchen, purchase order 1234', 'Kitchen'],
    ['po-2024-9203 bathroom', 'bathroom'],
    ['厨房翻新 PO编号：8171', '厨房翻新'],
    ['厨房翻新 PO号 8171', '厨房翻新'],
    ['采购单号：8171 厨房翻新', '厨房翻新'],
    ['订单号 8171 厨房翻新', '厨房翻新'],
  ];
  it.each(cases)('%s → %s', (input, expected) => {
    expect(stripPoTokens(input, 'title')).toBe(expected);
    expect(stripPoTokens(input, 'text')).toBe(expected);
  });

  it('PO label alone without a number is left', () => {
    expect(stripPoTokens('PO Box Renovation', 'title')).toBe('PO Box Renovation');
  });
});

describe('stripPoTokens — slugs', () => {
  const cases: [string, string][] = [
    ['bathroom-renovation-26-76', 'bathroom-renovation'],
    ['kitchen-renovation-burnaby-26-76', 'kitchen-renovation-burnaby'],
    ['po-8171-bathroom-remodel', 'bathroom-remodel'],
    ['po-8171-bathroom-remodel-richmond', 'bathroom-remodel-richmond'],
    ['26-76-kitchen-1', 'kitchen-1'],
    ['kitchen-26-a76', 'kitchen'],
    ['kitchen-po8171', 'kitchen'],
    ['kitchen-po-2024-9203', 'kitchen'],
    ['26-76', ''],
  ];
  it.each(cases)('%s → %s', (input, expected) => {
    expect(stripPoTokens(input, 'slug')).toBe(expected);
  });

  it('known letter-form token is removed as segments', () => {
    expect(stripPoTokens('kitchen-26-abc7-reno', 'slug', { knownTokens: ['26-ABC7'] })).toBe('kitchen-reno');
  });

  it('legit numeric slugs survive', () => {
    expect(stripPoTokens('2-storey-house-renovation', 'slug')).toBe('2-storey-house-renovation');
    expect(stripPoTokens('2026-2027-kitchen', 'slug')).toBe('2026-2027-kitchen');
    expect(stripPoTokens('kitchen-2026-12-10', 'slug')).toBe('kitchen-2026-12-10');
    expect(stripPoTokens('kitchen-10-12-weeks', 'slug')).toBe('kitchen-10-12-weeks');
    expect(stripPoTokens('12-inch-tile-bathroom', 'slug')).toBe('12-inch-tile-bathroom');
    expect(stripPoTokens('port-moody-pool-house', 'slug')).toBe('port-moody-pool-house');
  });
});

describe('stripPoTokens — legitimate numbers survive (title and text kinds)', () => {
  const legit = [
    '2-storey House Renovation',
    '2-car garage conversion',
    '1200 sq ft basement',
    '1,200 sq ft basement',
    '2026 Kitchen Renovation',
    'Completed 2026-2027',
    'Budget $25,000',
    'Budget $15K–$72K',
    'Budget $10-15K',
    '12-inch tile',
    '3-piece bathroom',
    'Call 604-555-1234',
    'Call (604) 555-1234',
    'Finished 2026-12-10',
    'Done in 10-12 weeks',
    'Within 24-48 hours',
    'Lasts 12-15 years',
    'Saves 15-20%',
    '5-star reviews',
    'Port Moody Kitchen',
    'Popular choice',
    'Backyard pool',
    'Model ABC-1234 faucet',
  ];
  it.each(legit)('%s', (text) => {
    expect(stripPoTokens(text, 'title')).toBe(text);
    expect(stripPoTokens(text, 'text', known)).toBe(text);
  });

  it('KNOWN false positives in titles (generic net) — documented in the PR', () => {
    expect(stripPoTokens('Unit 12-345 Oak St Condo', 'title')).toBe('Unit Oak St Condo');
    expect(stripPoTokens('Kitchen Refresh in 10-12', 'title')).toBe('Kitchen Refresh in');
  });

  it('prose kind has no generic net: an unknown bare range is kept', () => {
    expect(stripPoTokens('Pick 10-12 tiles.', 'text')).toBe('Pick 10-12 tiles.');
  });

  it('known year-like token never erases a year', () => {
    const tokens = collectPoTokens({ notes: 'PO 2026', poNumbers: ['PO 2026'] });
    expect(tokens).not.toContain('2026');
    expect(stripPoTokens('2026 Kitchen Renovation', 'title', { knownTokens: tokens })).toBe('2026 Kitchen Renovation');
  });
});

describe('extractPoNumber / normalisePoNumber / resolvePoNumber — PO field', () => {
  const table: [string, string | null][] = [
    ['26-76 Bathroom', '26-76'],
    ['26-76', '26-76'],
    ['26-76-bathroom', '26-76'],
    ['26-A76 Kitchen', '26-A76'],
    ['PO-8171', 'PO-8171'],
    ['PO 12345', 'PO 12345'],
    ['PO-2024-9203', 'PO-2024-9203'],
    ['Kitchen reno', null],
    ['2828-van', null],
    ['12-inch tile', null],
    ['', null],
  ];
  it.each(table)('extractPoNumber(%j) → %j', (input, expected) => {
    expect(extractPoNumber(input)).toBe(expected);
  });

  it('null/undefined → null', () => {
    expect(extractPoNumber(null)).toBeNull();
    expect(extractPoNumber(undefined)).toBeNull();
  });

  it('AI value kept as-is, trimmed to the YY-PO token when longer', () => {
    expect(normalisePoNumber('PO-2024-9203')).toBe('PO-2024-9203');
    expect(normalisePoNumber('PO 12345')).toBe('PO 12345');
    expect(normalisePoNumber('26-76 Bathroom')).toBe('26-76');
    expect(normalisePoNumber('  ')).toBe('');
  });

  it('save-time resolution: AI value → ZIP → folder → null', () => {
    expect(resolvePoNumber('', ['26-76 Bathroom', '26-76 Bathroom'])).toBe('26-76');
    expect(resolvePoNumber('PO-8171', ['26-76 Bathroom'])).toBe('PO-8171');
    expect(resolvePoNumber(undefined, ['2828-van', '26-11 Kitchen'])).toBe('26-11');
    expect(resolvePoNumber('', ['Kitchen reno', 'Kitchen'])).toBeNull();
    expect(resolvePoNumber(null, [undefined, ''])).toBeNull();
  });
});

describe('collectPoTokens', () => {
  it('collects ZIP/folder prefix, notes labels and AI poNumber (#428 review: no bare notes numbers)', () => {
    const tokens = collectPoTokens({
      names: ['26-76 Bathroom', 'Kitchen', undefined],
      notes: 'PO编号：PO-8171\n26-11 Kitchen in Burnaby\n10-12 weeks',
      poNumbers: ['PO 12345'],
    });
    expect(tokens).toEqual(expect.arrayContaining(['26-76', 'PO-8171', 'PO 12345']));
    // unlabelled notes numbers and pure numbers not in the ZIP/folder are not tokens
    for (const t of ['26-11', '10-12', '8171', '12345']) expect(tokens).not.toContain(t);
  });
});

function fullProject(value: string): ProjectDescription {
  const keys = Object.keys(PROJECT_PO_PLAN) as (keyof ProjectDescription)[];
  const obj = Object.fromEntries(keys.map((k) => [k, value])) as unknown as ProjectDescription;
  return { ...obj, serviceType: 'bathroom', spaceTypeEn: 'House', selectedScopes: ['Tiling'], detectedLanguage: 'en' };
}

describe('sanitizeProjectDescription / sanitizeSiteDescription — every schema field', () => {
  it('every public project field in every locale is cleaned; internal fields untouched', () => {
    const input = fullProject('Bathroom Renovation 26-76 PO-8171');
    const out = sanitizeProjectDescription(input, known);
    for (const [key, kind] of Object.entries(PROJECT_PO_PLAN)) {
      const v = out[key as keyof ProjectDescription];
      if (kind === 'internal') {
        expect(v, key).toEqual(input[key as keyof ProjectDescription]);
      } else {
        expect(String(v), key).not.toMatch(/26-76|8171/);
      }
    }
    expect(out.poNumber).toBe('Bathroom Renovation 26-76 PO-8171');
    expect(out.slug).toBe('bathroom-renovation');
    expect(out.titleEn).toBe('Bathroom Renovation');
  });

  it('every public site field is cleaned', () => {
    const keys = Object.keys(SITE_PO_PLAN) as (keyof SiteDescription)[];
    const input = {
      ...(Object.fromEntries(keys.map((k) => [k, '全屋翻新 26-76'])) as unknown as SiteDescription),
      spaceTypeEn: 'House',
      detectedLanguage: 'zh' as const,
    };
    const out = sanitizeSiteDescription(input, known);
    for (const [key, kind] of Object.entries(SITE_PO_PLAN)) {
      if (kind === 'internal') continue;
      expect(String(out[key as keyof SiteDescription]), key).not.toContain('26-76');
    }
    expect(out.poNumber).toBe('全屋翻新 26-76');
    expect(out.slug).toBe('site'); // non-ASCII title → no slug → 'site'
  });

  it('empty slug after cleaning falls back to title, then service type, then project', () => {
    const base = fullProject('x');
    expect(sanitizeProjectDescription({ ...base, slug: '26-76', titleEn: 'Kitchen Refresh 26-76' }).slug).toBe(
      'kitchen-refresh',
    );
    expect(sanitizeProjectDescription({ ...base, slug: 'po-8171', titleEn: '26-76', serviceType: 'kitchen' }).slug).toBe(
      'kitchen',
    );
    expect(sanitizeProjectDescription({ ...base, slug: '26-76', titleEn: '', serviceType: null }).slug).toBe('project');
    expect(sanitizeSlug('26-76', ['26-76', 'bathroom-renovation'])).toBe('bathroom-renovation');
  });

  it('two slugs that collide after cleaning are made unique by ensureUniqueSlug', () => {
    const existing: string[] = [];
    const a = ensureUniqueSlug(sanitizeSlug('bathroom-renovation-26-76', []), existing);
    existing.push(a);
    const b = ensureUniqueSlug(sanitizeSlug('bathroom-renovation-26-77', []), existing);
    expect(a).toBe('bathroom-renovation');
    expect(b).toBe('bathroom-renovation-2');
  });
});

describe('buildPairAltTexts', () => {
  it('alt text never carries the PO, en and zh', () => {
    const alts = buildPairAltTexts(
      { titleEn: 'Bathroom Renovation Project 26-76', titleZh: '浴室翻新项目 26-76' },
      { beforeUrl: 'b', afterUrl: 'a' },
      0,
      known,
    );
    expect(alts).toEqual({
      beforeAltTextEn: 'Bathroom Renovation Project - Before 1',
      beforeAltTextZh: '浴室翻新项目 - 改造前 1',
      afterAltTextEn: 'Bathroom Renovation Project - After 1',
      afterAltTextZh: '浴室翻新项目 - 改造后 1',
    });
  });

  it('missing side gives null', () => {
    const alts = buildPairAltTexts({ titleEn: 'Kitchen', titleZh: '厨房' }, { beforeUrl: null, afterUrl: 'a' }, 2);
    expect(alts.beforeAltTextEn).toBeNull();
    expect(alts.afterAltTextEn).toBe('Kitchen - After 3');
  });
});
