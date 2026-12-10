import { describe, it, expect, vi, afterEach } from 'vitest';
import { createKeyGenerator } from '@/lib/batch/client-zip-extractor';
import { buildKeyStem, stripPoPrefix } from '@/lib/batch/photo-naming';
import type { ExtractedImage } from '@/lib/batch/types';

function img(path: string): ExtractedImage {
  return { path, data: new Uint8Array([1]), mimeType: 'image/jpeg' };
}

/** A "YY-PO" style fragment, e.g. "26-76". */
const PO_FRAGMENT = /\d\d-\d+/;

describe('buildKeyStem — PO number never reaches the key', () => {
  it.each([
    ['26-76 Kitchen 1A.jpg', 'proj-kitchen-after-1'],
    ['26-76 Kitchen 1B.jpg', 'proj-kitchen-before-1'],
    ['26-76  Master Bath_Room 12b.PNG', 'proj-master-bath-room-before-12'],
    ['26-76_Kitchen-1A.jpeg', 'proj-kitchen-after-1'],
    ['26-A76 Kitchen 2A.jpg', 'proj-kitchen-after-2'],
    ['26-76 1A.jpg', 'proj-after-1'],
    ['26-76 厨房 3B.jpg', 'proj-before-3'],
    ['26-76 Kitchen 1C.jpg', 'proj-kitchen-photo-1'],
    ['26-76 Kitchen 1000A.jpg', 'proj-kitchen-after-1000'],
  ])('company name %s → %s', (name, expected) => {
    const stem = buildKeyStem('proj', `Folder/${name}`);
    expect(stem).toBe(expected);
    expect(stem).not.toMatch(PO_FRAGMENT);
  });

  it('strips a leading YY-PO token from non-company names too', () => {
    expect(buildKeyStem('proj', '26-76 Kitchen.jpg')).toBe('proj-kitchen');
    expect(buildKeyStem('proj', '26-76 Kitchen 1.jpg')).toBe('proj-kitchen-1');
    expect(buildKeyStem('proj', '26-76.jpg')).toBe('proj-img');
  });

  it('strips a leading YY-PO token from the folder-derived slug prefix', () => {
    expect(buildKeyStem('26-76-bathroom', '26-76 Bathroom 1A.jpg')).toBe('bathroom-bathroom-after-1');
    expect(buildKeyStem('26-76', 'after-1.jpg')).toBe('batch-after-1');
    expect(buildKeyStem('26-76-bathroom', 'x.jpg')).not.toMatch(PO_FRAGMENT);
  });

  it('legacy names keep the exact legacy stem', () => {
    expect(buildKeyStem('richmond-whole-house', 'Richmond Whole House/Kitchen/before-1.jpg'))
      .toBe('richmond-whole-house-before-1');
    expect(buildKeyStem('proj', 'P/After 2.JPG')).toBe('proj-after-2');
    expect(buildKeyStem('proj', 'P/island_detail.png')).toBe('proj-island-detail');
    expect(buildKeyStem('proj', 'P/hero.jpg')).toBe('proj-hero');
    expect(buildKeyStem('2828-van', 'P/product-1.jpg')).toBe('2828-van-product-1');
  });

  it('stripPoPrefix only touches a leading YY-PO token', () => {
    expect(stripPoPrefix('26-76 Kitchen')).toBe('Kitchen');
    expect(stripPoPrefix('26-76-kitchen')).toBe('kitchen');
    expect(stripPoPrefix('kitchen 26-76')).toBe('kitchen 26-76');
    expect(stripPoPrefix('2026-12 photo')).toBe('2026-12 photo');
    expect(stripPoPrefix('before-1')).toBe('before-1');
  });
});

describe('createKeyGenerator', () => {
  afterEach(() => vi.restoreAllMocks());

  it('builds full keys from the PO-free stem', () => {
    vi.spyOn(Date, 'now').mockReturnValue(36 ** 7); // base36 "10000000"
    vi.spyOn(crypto, 'getRandomValues').mockImplementation((arr) => arr);
    const gen = createKeyGenerator();
    expect(gen('26-76-bathroom', img('26-76 Bathroom/26-76 Bathroom 1A.JPG')))
      .toBe('uploads/admin/bathroom-bathroom-after-1-1000000000000000-0.jpg');
    expect(gen('richmond', img('R/before-2.png')))
      .toBe('uploads/admin/richmond-before-2-1000000000000000-1.png');
  });

  it('no PO fragment in any key for company-format files (real time/random)', () => {
    const gen = createKeyGenerator();
    const names = ['26-76 Kitchen 1A.jpg', '26-76 Kitchen 1B.jpg', '26-76 Bathroom 2A.png', '25-1234 Deck 3B.webp'];
    for (const name of names) {
      const key = gen('26-76-kitchen', img(`26-76 Kitchen/${name}`));
      // Only the stem is human-derived; the suffix is timestamp/random/sequence.
      const stem = key.replace(/^uploads\/admin\//, '').replace(/-[a-z0-9]+-[a-z0-9]+\.[a-z]+$/, '');
      expect(stem).not.toMatch(PO_FRAGMENT);
      expect(key).not.toContain('26-76');
      expect(key).not.toContain('25-1234');
      expect(key).toMatch(/^uploads\/admin\/[a-z0-9._\-/]+$/i); // presign-batch S3_KEY_PATTERN
    }
  });
});
