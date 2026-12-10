/**
 * PR #428 review follow-ups:
 *  1. a title that is empty after the PO scrub falls back to the SAME-language
 *     fallback title (never "", never an alt like " - Before 1");
 *  2. unlabelled numbers in notes never become strip-everywhere tokens, and a
 *     pure number behind a PO label is only a token if YY-PO or in the ZIP/folder;
 *  3. ref/job/项目编号/工单号 labels + known-token separator variants;
 *  4. AI poNumber "Bathroom 26-76" → "26-76".
 */
import { describe, it, expect, vi } from 'vitest';

vi.mock('@/lib/ai/content-optimizer', () => ({ optimizeSiteDescription: vi.fn(), optimizeProjectDescription: vi.fn() }));
vi.mock('@/lib/db', () => ({ db: {} }));

import {
  applyTitleFallbacks,
  buildPairAltTexts,
  collectPoTokens,
  DEFAULT_PROJECT_TITLE,
  DEFAULT_SITE_TITLE,
  isUsableTitle,
  normalisePoNumber,
  resolvePoNumber,
  sanitizeProjectDescription,
  sanitizeSiteDescription,
  stripPoTokens,
} from '@/lib/batch/po-sanitize';
import { fallbackProjectData, fallbackSiteData } from '@/lib/batch/batch-processor';
import type { ProjectDescription, SiteDescription } from '@/lib/ai/content-optimizer';

const serviceTypeMap = { bathroom: { en: 'Bathroom Renovation', zh: '浴室装修' } };
const projectFallback = fallbackProjectData('bathroom', serviceTypeMap);
const projectTitles = { en: projectFallback.titleEn, zh: projectFallback.titleZh };
const siteFallback = fallbackSiteData('26-76');
const siteTitles = { en: siteFallback.titleEn, zh: siteFallback.titleZh };
const known = { knownTokens: ['26-76', 'PO-8171'] };

function project(titleEn: string, titleZh: string): ProjectDescription {
  return {
    ...(projectFallback as unknown as ProjectDescription),
    slug: 'bathroom-renovation-26-76',
    titleEn,
    titleZh,
    serviceType: 'bathroom',
    poNumber: '',
    selectedScopes: [],
    detectedLanguage: 'en',
  };
}

function site(titleEn: string, titleZh: string): SiteDescription {
  return {
    ...(siteFallback as unknown as SiteDescription),
    slug: 'whole-house-26-76',
    titleEn,
    titleZh,
    poNumber: '',
    detectedLanguage: 'en',
  };
}

describe('empty-after-sanitize title fallback', () => {
  it('fallback titles are themselves usable and PO-free', () => {
    expect(projectTitles).toEqual({ en: 'Bathroom Renovation', zh: expect.stringContaining('浴室') });
    expect(isUsableTitle(siteTitles.en) && isUsableTitle(siteTitles.zh)).toBe(true);
    expect(JSON.stringify(siteTitles)).not.toContain('26-76');
  });

  it.each([
    ['', false],
    ['   ', false],
    [' – ', false],
    ['()', false],
    ['|', false],
    ['厨房', true],
    ['Kitchen', true],
  ])('isUsableTitle(%j) → %s', (title, ok) => {
    expect(isUsableTitle(title)).toBe(ok);
  });

  const cases: [string, string, string, { en: 'fallback' | 'keep'; zh: 'fallback' | 'keep' }][] = [
    ['en-only empty', '26-76', '浴室翻新项目 26-76', { en: 'fallback', zh: 'keep' }],
    ['zh-only empty', 'Bathroom Renovation Project 26-76', 'PO编号：PO-8171', { en: 'keep', zh: 'fallback' }],
    ['both empty', '26-76', '26-76', { en: 'fallback', zh: 'fallback' }],
    ['title is only "PO-8171"', 'PO-8171', 'PO-8171', { en: 'fallback', zh: 'fallback' }],
    ['title is PO + punctuation', '26-76 –', '（26-76）', { en: 'fallback', zh: 'fallback' }],
  ];

  describe('project path (sanitizeProjectDescription + fallbackProjectData)', () => {
    it.each(cases)('%s', (_name, en, zh, expected) => {
      const out = sanitizeProjectDescription(project(en, zh), { ...known, titleFallbacks: projectTitles });
      expect(out.titleEn).toBe(expected.en === 'fallback' ? projectTitles.en : 'Bathroom Renovation Project');
      expect(out.titleZh).toBe(expected.zh === 'fallback' ? projectTitles.zh : '浴室翻新项目');
      expect(out.slug).toBe('bathroom-renovation');
    });

    it('an empty zh never borrows the en fallback (same language only)', () => {
      const out = sanitizeProjectDescription(project('Kitchen', '26-76'), { ...known, titleFallbacks: projectTitles });
      expect(out.titleZh).toBe(projectTitles.zh);
      expect(out.titleZh).not.toBe(out.titleEn);
    });

    it('no caller fallback → DEFAULT_PROJECT_TITLE, never ""', () => {
      const out = sanitizeProjectDescription(project('26-76', 'PO-8171'), known);
      expect(out.titleEn).toBe(DEFAULT_PROJECT_TITLE.en);
      expect(out.titleZh).toBe(DEFAULT_PROJECT_TITLE.zh);
    });

    it('a caller fallback that is itself only a PO is skipped', () => {
      const out = applyTitleFallbacks({ titleEn: '', titleZh: '' }, { en: '26-76', zh: 'PO 26-76' }, DEFAULT_PROJECT_TITLE, known);
      expect(out).toEqual({ titleEn: DEFAULT_PROJECT_TITLE.en, titleZh: DEFAULT_PROJECT_TITLE.zh });
    });

    it('usable titles are left untouched (same object)', () => {
      const data = { titleEn: 'Kitchen', titleZh: '厨房' };
      expect(applyTitleFallbacks(data, projectTitles, DEFAULT_PROJECT_TITLE)).toBe(data);
    });
  });

  describe('site path (sanitizeSiteDescription + fallbackSiteData)', () => {
    it.each(cases)('%s', (_name, en, zh, expected) => {
      const out = sanitizeSiteDescription(site(en, zh), { ...known, titleFallbacks: siteTitles });
      expect(out.titleEn).toBe(expected.en === 'fallback' ? siteTitles.en : 'Bathroom Renovation Project');
      expect(out.titleZh).toBe(expected.zh === 'fallback' ? siteTitles.zh : '浴室翻新项目');
      expect(out.slug).toBe('whole-house');
    });

    it('no caller fallback → DEFAULT_SITE_TITLE', () => {
      const out = sanitizeSiteDescription(site('26-76', '26-76'), known);
      expect(out.titleEn).toBe(DEFAULT_SITE_TITLE.en);
      expect(out.titleZh).toBe(DEFAULT_SITE_TITLE.zh);
    });
  });

  describe('alt texts are never " - Before 1"', () => {
    it.each(cases)('%s — alts built from the fallback-applied titles', (_name, en, zh) => {
      const data = sanitizeProjectDescription(project(en, zh), { ...known, titleFallbacks: projectTitles });
      const alts = buildPairAltTexts(data, { beforeUrl: 'b', afterUrl: 'a' }, 0, known);
      for (const alt of Object.values(alts)) {
        expect(alt).toMatch(/^[^\s-]/);
        expect(alt).not.toMatch(/26-76|8171/);
      }
    });

    it('last-resort default inside buildPairAltTexts when handed PO-only titles', () => {
      const alts = buildPairAltTexts({ titleEn: '26-76', titleZh: 'PO-8171' }, { beforeUrl: 'b', afterUrl: null }, 0, known);
      expect(alts.beforeAltTextEn).toBe(`${DEFAULT_PROJECT_TITLE.en} - Before 1`);
      expect(alts.beforeAltTextZh).toBe(`${DEFAULT_PROJECT_TITLE.zh} - 改造前 1`);
    });
  });
});

describe('collectPoTokens — bare numbers in notes are not PO tokens', () => {
  it('"Tile 12-24 was chosen." keeps 12-24 in descriptions when notes mention 12-24', () => {
    const tokens = collectPoTokens({ names: ['Bathroom'], notes: 'Tile 12-24 was chosen.\n12-24 grout lines' });
    expect(tokens).not.toContain('12-24');
    expect(stripPoTokens('Tile 12-24 was chosen.', 'text', { knownTokens: tokens })).toBe('Tile 12-24 was chosen.');
  });

  it('unlabelled YY-PO-shaped line start in notes is not a token either', () => {
    expect(collectPoTokens({ notes: '26-11 Kitchen in Burnaby\n10-12 weeks' })).toEqual([]);
  });

  it('"PO 8171" in notes: bare 8171 is NOT known, so "8171 No. 3 Road" survives, but "PO 8171" is stripped', () => {
    const notes = 'PO 8171\nAddress: 8171 No. 3 Road, Richmond';
    const tokens = collectPoTokens({ names: ['Kitchen', '2828-van'], notes, poNumbers: ['8171'] });
    expect(tokens).not.toContain('8171');
    expect(stripPoTokens('Kitchen at 8171 No. 3 Road.', 'text', { knownTokens: tokens })).toBe('Kitchen at 8171 No. 3 Road.');
    expect(stripPoTokens('Kitchen (PO 8171) at 8171 No. 3 Road.', 'text', { knownTokens: tokens })).toBe(
      'Kitchen at 8171 No. 3 Road.',
    );
    expect(stripPoTokens('Kitchen Renovation PO#8171', 'title', { knownTokens: tokens })).toBe('Kitchen Renovation');
  });

  it('ZIP name "8171 Kitchen" + notes "PO 8171" → 8171 IS a known token', () => {
    const tokens = collectPoTokens({ names: ['8171 Kitchen'], notes: 'PO 8171' });
    expect(tokens).toContain('8171');
    expect(stripPoTokens('Kitchen 8171 refresh.', 'text', { knownTokens: tokens })).toBe('Kitchen refresh.');
  });

  it('a number only CONTAINED in a longer name token does not count ("26-8171 Kitchen")', () => {
    expect(collectPoTokens({ names: ['26-8171 Kitchen'], notes: 'PO 8171' })).not.toContain('8171');
  });

  it('YY-PO "PO 26-76" is known without any ZIP/folder', () => {
    const tokens = collectPoTokens({ notes: 'PO 26-76' });
    expect(tokens).toContain('26-76');
    expect(stripPoTokens('Bathroom 26-76 with new tile.', 'text', { knownTokens: tokens })).toBe('Bathroom with new tile.');
  });

  it('values with letters stay known ("PO编号：PO-8171", "PO 26-A76")', () => {
    const tokens = collectPoTokens({ notes: 'PO编号：PO-8171\nPO 26-A76' });
    expect(tokens).toEqual(expect.arrayContaining(['PO-8171', '26-A76']));
    expect(tokens).not.toContain('8171');
  });

  it('AI poNumber follows the same rule ("PO 12345" → only the labelled form is known)', () => {
    const tokens = collectPoTokens({ poNumbers: ['PO 12345', '26-76 Bathroom'] });
    expect(tokens).toEqual(expect.arrayContaining(['PO 12345', '26-76']));
    expect(tokens).not.toContain('12345');
  });
});

describe('optional: ref/job labels and known-token variants', () => {
  it.each([
    ['Bathroom Renovation (Ref: 26-76)', 'Bathroom Renovation'],
    ['Bathroom Renovation – Job #26-76', 'Bathroom Renovation'],
    ['Kitchen Reference No. 4411', 'Kitchen Reference No. 4411'], // no ":"/"#" → not a label
    ['项目编号 26-76 浴室翻新', '浴室翻新'],
    ['浴室翻新 工单号：4411', '浴室翻新'],
    ['浴室翻新（工单编号：4411）', '浴室翻新'],
  ])('title %j → %j', (input, expected) => {
    expect(stripPoTokens(input, 'title')).toBe(expected);
  });

  it.each([
    ['Job 2 of 3 was the tile.', 'Job 2 of 3 was the tile.'],
    ['We refinished 12 cabinets.', 'We refinished 12 cabinets.'],
    ['See the job: done in 3 days.', 'See the job: done in 3 days.'],
    ['Client ref: 4411 requested a tub.', 'Client requested a tub.'],
  ])('prose %j → %j', (input, expected) => {
    expect(stripPoTokens(input, 'text')).toBe(expected);
  });

  it('known token variants 26_76 / 26 76 / 26–76 / 26—76 are stripped', () => {
    const opts = { knownTokens: ['26-76'] };
    expect(stripPoTokens('Bathroom 26_76 Renovation', 'title', opts)).toBe('Bathroom Renovation');
    expect(stripPoTokens('Bathroom 26 76 with tile.', 'text', opts)).toBe('Bathroom with tile.');
    expect(stripPoTokens('Bathroom 26–76 with tile.', 'text', opts)).toBe('Bathroom with tile.');
    expect(stripPoTokens('浴室 26—76 全新瓷砖。', 'text', opts)).toBe('浴室 全新瓷砖。');
    expect(stripPoTokens('bathroom-26_76-reno', 'slug', opts)).toBe('bathroom-reno');
  });

  it('a bare "26 76" that is NOT a known token is never touched', () => {
    expect(stripPoTokens('Rooms 26 76 apart', 'title')).toBe('Rooms 26 76 apart');
    expect(stripPoTokens('Rooms 26 76 apart', 'text', { knownTokens: ['26-77'] })).toBe('Rooms 26 76 apart');
  });
});

describe('optional: AI poNumber with extra words is trimmed to the YY-PO token', () => {
  it.each([
    ['Bathroom 26-76', '26-76'],
    ['Smith Bathroom 26-A76', '26-A76'],
    ['26-76 Bathroom', '26-76'],
    ['PO-8171', 'PO-8171'],
    ['PO-2024-9203', 'PO-2024-9203'],
    ['PO 12345', 'PO 12345'],
    ['2024-9203', '2024-9203'],
    ['Smith job', 'Smith job'],
  ])('normalisePoNumber(%j) → %j', (input, expected) => {
    expect(normalisePoNumber(input)).toBe(expected);
  });

  it('resolvePoNumber uses the trimmed AI value', () => {
    expect(resolvePoNumber('Bathroom 26-76', ['Kitchen'])).toBe('26-76');
  });
});
