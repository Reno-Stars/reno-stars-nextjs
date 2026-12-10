/**
 * save-site route (#428 review): a site title that is only a PO is replaced by
 * the same-language fallbackSiteData title BEFORE the alt texts are built.
 */
import { describe, it, expect, vi, beforeEach } from 'vitest';
import type { NextRequest } from 'next/server';
import type { SiteDescription } from '@/lib/ai/content-optimizer';

const { inserted } = vi.hoisted(() => ({ inserted: [] as { values: unknown }[] }));

vi.mock('@/lib/admin/auth', () => ({ validateSession: async () => true, isValidUUID: () => true }));
vi.mock('@/lib/db/queries', () => ({ getServiceTypeMap: async () => ({}) }));
vi.mock('@/lib/ai/content-optimizer', () => ({ optimizeSiteDescription: vi.fn(), optimizeProjectDescription: vi.fn() }));
vi.mock('@/lib/db', () => ({
  db: {
    insert: () => ({
      values: (values: unknown) => {
        inserted.push({ values });
        const p = Promise.resolve(undefined) as Promise<undefined> & { returning: () => Promise<{ id: string }[]> };
        p.returning = () => Promise.resolve([{ id: 'site-1' }]);
        return p;
      },
    }),
  },
}));
vi.mock('@/lib/batch/batch-processor', async (importOriginal) => ({
  ...(await importOriginal<typeof import('@/lib/batch/batch-processor')>()),
  getExistingSlugs: async () => [],
  cleanupOrphanedSite: async () => undefined,
}));

import { POST } from '@/app/admin/(dashboard)/batch-upload/api/[jobId]/save-site/route';
import { fallbackSiteData } from '@/lib/batch/batch-processor';

function aiSite(titleEn: string, titleZh: string): SiteDescription {
  return {
    ...(fallbackSiteData('Smith') as unknown as SiteDescription),
    slug: 'whole-house-26-76',
    titleEn,
    titleZh,
    poNumber: '',
    detectedLanguage: 'en',
  };
}

async function post(folderName: string, aiMetadata: SiteDescription | null) {
  const body = {
    site: {
      folderName,
      heroImageUrl: null,
      imagePairs: [{ index: 1, beforeUrl: 'https://r2/b1.jpg', afterUrl: 'https://r2/a1.jpg' }],
      productsText: null,
      productImageUrls: {},
      aiMetadata,
    },
    projects: [],
    zipBaseName: `${folderName}.zip`.replace(/\.zip$/, ''),
  };
  const req = { json: async () => body } as unknown as NextRequest;
  const res = await POST(req, { params: Promise.resolve({ jobId: 'job-1' }) });
  expect(res.status).toBe(200);
  const row = inserted[0].values as Record<string, unknown>;
  const pairs = inserted[1].values as Record<string, unknown>[];
  return { row, pairs };
}

beforeEach(() => {
  inserted.length = 0;
});

describe('save-site — empty-after-sanitize title fallback', () => {
  const fb = fallbackSiteData('26-76 Smith Residence');

  it.each([
    ['en-only empty', '26-76', '史密斯全屋翻新 26-76', { en: fb.titleEn, zh: '史密斯全屋翻新' }],
    ['zh-only empty', 'Smith Whole House Renovation 26-76', 'PO编号：PO-8171', { en: 'Smith Whole House Renovation', zh: fb.titleZh }],
    ['both empty', 'PO-8171', '26-76', { en: fb.titleEn, zh: fb.titleZh }],
  ])('%s', async (_n, titleEn, titleZh, expected) => {
    const { row, pairs } = await post('26-76 Smith Residence', aiSite(titleEn, titleZh));
    expect(row.titleEn).toBe(expected.en);
    expect(row.titleZh).toBe(expected.zh);
    expect(row.slug).toBe('whole-house');
    expect(row.poNumber).toBe('26-76');
    expect(pairs[0].beforeAltTextEn).toBe(`${expected.en} - Before 1`);
    expect(pairs[0].afterAltTextZh).toBe(`${expected.zh} - 改造后 1`);
    expect(JSON.stringify({ ...row, poNumber: '' })).not.toMatch(/26-76|8171/);
  });

  it('fallback title for a PO-only folder ("26-76") is the generic whole-house title', async () => {
    const { row, pairs } = await post('26-76', aiSite('26-76', '26-76'));
    const generic = fallbackSiteData('26-76');
    expect(row.titleEn).toBe(generic.titleEn);
    expect(row.titleZh).toBe(generic.titleZh);
    expect(String(pairs[0].beforeAltTextEn)).toMatch(/^Whole House/);
  });
});
