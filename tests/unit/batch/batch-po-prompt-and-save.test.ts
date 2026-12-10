import { describe, it, expect, vi, beforeEach } from 'vitest';

const { optimizeSiteDescription, optimizeProjectDescription, inserted } = vi.hoisted(() => ({
  optimizeSiteDescription: vi.fn(),
  optimizeProjectDescription: vi.fn(),
  inserted: [] as { table: unknown; values: unknown }[],
}));

vi.mock('@/lib/ai/content-optimizer', () => ({ optimizeSiteDescription, optimizeProjectDescription }));

// Minimal drizzle stand-in: records every insert, returns a fake id.
vi.mock('@/lib/db', () => ({
  db: {
    insert: (table: unknown) => ({
      values: (values: unknown) => {
        inserted.push({ table, values });
        const p = Promise.resolve(undefined) as Promise<undefined> & { returning: () => Promise<{ id: string }[]> };
        p.returning = () => Promise.resolve([{ id: 'p-1' }]);
        return p;
      },
    }),
  },
}));

import {
  generateProjectMetadata,
  generateSiteMetadata,
  saveProjectFromUrls,
  type SaveProjectInput,
} from '@/lib/batch/batch-processor';
import type { ProjectDescription } from '@/lib/ai/content-optimizer';
import type { BatchError } from '@/lib/batch/types';

const serviceTypeMap = { bathroom: { en: 'Bathroom Renovation', zh: '浴室装修' } };

beforeEach(() => {
  optimizeProjectDescription.mockReset().mockResolvedValue({ corrections: [] });
  inserted.length = 0;
});

describe('generateProjectMetadata — ZIP name is no longer copyable reference text', () => {
  it('standalone "26-76 Bathroom.zip": prompt has no ZIP name / PO, known tokens carry the PO', async () => {
    await generateProjectMetadata('26-76 Bathroom', 'bathroom', null, serviceTypeMap, false, '26-76 Bathroom');
    const [prompt, , , options] = optimizeProjectDescription.mock.calls[0];
    expect(prompt).not.toContain('26-76');
    expect(prompt).not.toMatch(/Reference\/PO number/i);
    expect(prompt).toContain('project: Bathroom.');
    expect(options).toEqual({
      knownPoTokens: ['26-76'],
      titleFallbacks: { en: 'Bathroom Renovation', zh: expect.stringContaining('浴室') },
    });
  });

  it('with notes: notes PO is passed as a known token, ZIP hint still absent', async () => {
    await generateProjectMetadata('26-76 Bathroom', 'bathroom', 'PO编号：PO-8171\nnew tub', serviceTypeMap, true, '26-76 Bathroom');
    const [prompt, , , options] = optimizeProjectDescription.mock.calls[0];
    expect(prompt).not.toMatch(/Reference\/PO number/i);
    expect(prompt).not.toContain('26-76');
    expect(options.knownPoTokens).toEqual(expect.arrayContaining(['26-76', 'PO-8171']));
  });

  it('legacy ZIP name without a YY-PO gives no tokens and no hint', async () => {
    await generateProjectMetadata('Bathroom', 'bathroom', null, serviceTypeMap, false, '2828-van');
    const [prompt, , , options] = optimizeProjectDescription.mock.calls[0];
    expect(prompt).not.toContain('2828-van');
    expect(options).toMatchObject({ knownPoTokens: [] });
  });
});

describe('generateSiteMetadata — passes same-language fallback titles', () => {
  it('PO-only folder "26-76" → whole-house fallback titles for the empty-title case', async () => {
    optimizeSiteDescription.mockReset().mockResolvedValue({});
    await generateSiteMetadata('26-76', null);
    const [prompt, options] = optimizeSiteDescription.mock.calls[0];
    expect(prompt).not.toContain('26-76');
    expect(options.knownPoTokens).toEqual(['26-76']);
    expect(options.titleFallbacks.en).toMatch(/Whole House/);
    expect(options.titleFallbacks.zh).toMatch(/全屋/);
  });
});

const project: SaveProjectInput = {
  folderName: '26-76 Bathroom',
  serviceType: 'bathroom',
  heroImageUrl: null,
  imagePairs: [{ index: 1, beforeUrl: 'https://r2/b1.jpg', afterUrl: 'https://r2/a1.jpg' }],
  notes: null,
  productsText: null,
  productImageUrls: {},
};

function leaked(): ProjectDescription {
  return {
    serviceType: 'bathroom',
    slug: 'bathroom-renovation-26-76',
    titleEn: 'Bathroom Renovation Project 26-76',
    titleZh: '浴室翻新项目 26-76',
    locationCity: '',
    poNumber: '',
    budgetRange: '',
    durationEn: '',
    durationZh: '',
    spaceTypeEn: 'House',
    descriptionEn: 'Bathroom 26-76 with new tile.',
    descriptionZh: '浴室 26-76 全新瓷砖。',
    challengeEn: '',
    challengeZh: '',
    solutionEn: '',
    solutionZh: '',
    badgeEn: '',
    badgeZh: '',
    excerptEn: '',
    excerptZh: '',
    metaTitleEn: 'Bathroom Renovation 26-76 | Reno Stars',
    metaTitleZh: '浴室翻新 26-76 | Reno Stars',
    metaDescriptionEn: '',
    metaDescriptionZh: '',
    focusKeywordEn: '',
    focusKeywordZh: '',
    seoKeywordsEn: '',
    seoKeywordsZh: '',
    selectedScopes: [],
    detectedLanguage: 'en',
  };
}

async function save(aiProject: ProjectDescription | null, existing: string[] = []) {
  const errors: BatchError[] = [];
  await saveProjectFromUrls({
    project,
    aiProject,
    siteId: 's-1',
    displayOrder: 0,
    existingProjectSlugs: existing,
    errors,
    serviceTypeMap,
    zipBaseName: '26-76 Bathroom',
  });
  const row = inserted[0].values as Record<string, unknown>;
  const pairs = inserted.find((i) => Array.isArray(i.values) && (i.values as Record<string, unknown>[])[0]?.beforeImageUrl)
    ?.values as Record<string, unknown>[];
  return { row, pairs };
}

describe('saveProjectFromUrls — defensive scrub + PO field', () => {
  it('reproduction of the 2026-12-10 failure: public row is PO-free, poNumber = "26-76"', async () => {
    const { row, pairs } = await save(leaked());
    expect(row.slug).toBe('bathroom-renovation');
    expect(row.titleEn).toBe('Bathroom Renovation Project');
    expect(row.titleZh).toBe('浴室翻新项目');
    expect(row.metaTitleEn).toBe('Bathroom Renovation | Reno Stars');
    expect(row.descriptionEn).toBe('Bathroom with new tile.');
    expect(row.poNumber).toBe('26-76');
    expect(pairs[0].beforeAltTextEn).toBe('Bathroom Renovation Project - Before 1');
    expect(pairs[0].afterAltTextZh).toBe('浴室翻新项目 - 改造后 1');
    expect(JSON.stringify({ ...row, poNumber: '' })).not.toContain('26-76');
    expect(JSON.stringify(pairs)).not.toContain('26-76');
  });

  it('AI-extracted poNumber wins and is kept as-is', async () => {
    const { row } = await save({ ...leaked(), poNumber: 'PO-8171' });
    expect(row.poNumber).toBe('PO-8171');
  });

  it('fallback (no AI) uses a PO-free slug and the PO token', async () => {
    const { row } = await save(null);
    expect(row.slug).toBe('bathroom-renovation');
    expect(row.titleEn).toBe('Bathroom Renovation');
    expect(row.poNumber).toBe('26-76');
  });

  it.each([
    ['en-only empty', '26-76', '浴室翻新项目 26-76'],
    ['zh-only empty', 'Bathroom Renovation Project 26-76', 'PO-8171'],
    ['both empty', 'PO-8171', '26-76'],
  ])('PO-only title (%s) → same-language fallback title, alts never " - Before 1"', async (_n, titleEn, titleZh) => {
    const { row, pairs } = await save({ ...leaked(), titleEn, titleZh });
    expect(row.titleEn).toBe(titleEn.startsWith('Bathroom') ? 'Bathroom Renovation Project' : 'Bathroom Renovation');
    expect(row.titleZh).toEqual(titleZh.startsWith('浴室') ? '浴室翻新项目' : expect.stringContaining('浴室'));
    expect(String(row.titleEn).trim()).not.toBe('');
    expect(String(row.titleZh).trim()).not.toBe('');
    expect(pairs[0].beforeAltTextEn).toBe(`${row.titleEn} - Before 1`);
    expect(pairs[0].beforeAltTextZh).toBe(`${row.titleZh} - 改造前 1`);
    expect(JSON.stringify(pairs)).not.toMatch(/26-76|8171|"\s*-\s*(Before|After|改造)/);
  });

  it('cleaned slug collision gets a -2 suffix', async () => {
    const { row } = await save(leaked(), ['bathroom-renovation']);
    expect(row.slug).toBe('bathroom-renovation-2');
  });
});
