// @vitest-environment node
// (jsdom's TextDecoder rejects fflate's Node-realm Uint8Array, which would
// silently null out notes.txt in the end-to-end parseZip test.)
import { describe, it, expect } from 'vitest';
import { zipSync } from 'fflate';
import { pairImages, parseZip, parseZipStandalone } from '@/lib/batch/zip-parser';
import { parseCompanyPhotoName, normaliseScope } from '@/lib/batch/photo-naming';
import type { ExtractedImage, ImagePairEntry } from '@/lib/batch/types';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function img(path: string): ExtractedImage {
  return { path, data: new Uint8Array([1]), mimeType: 'image/jpeg' };
}

/** Compact view of pairs: [index, beforePath, afterPath] */
function view(pairs: ImagePairEntry[]): [number, string | null, string | null][] {
  return pairs.map((p) => [p.index, p.before?.path ?? null, p.after?.path ?? null]);
}

function pathsOf(names: string[]): ExtractedImage[] {
  return names.map((n) => img(`P/${n}`));
}

/**
 * Verbatim copy of pairImages() from origin/main 9c54c79b (before company
 * naming). Used as the regression oracle: for legacy-only folders the new
 * implementation must return exactly the same result.
 */
function legacyPairImages(images: ExtractedImage[]) {
  let heroImage: ExtractedImage | null = null;
  const beforeMap = new Map<number, ExtractedImage>();
  const afterMap = new Map<number, ExtractedImage>();
  const productImages = new Map<number, ExtractedImage>();
  const unpaired: ExtractedImage[] = [];
  for (const im of images) {
    const basename = im.path.split('/').pop()!;
    const nameWithoutExt = basename.replace(/\.[^.]+$/, '').toLowerCase();
    if (nameWithoutExt === 'hero') { heroImage = im; continue; }
    const productMatch = nameWithoutExt.match(/^product[- ](\d+)$/);
    if (productMatch) {
      const productIdx = parseInt(productMatch[1], 10);
      if (productIdx >= 1 && productIdx <= 999) productImages.set(productIdx, im);
      continue;
    }
    const beforeMatch = nameWithoutExt.match(/^before(?:[- ](\d+))?$/);
    const afterMatch = nameWithoutExt.match(/^after(?:[- ](\d+))?$/);
    if (beforeMatch) {
      const idx = beforeMatch[1] ? parseInt(beforeMatch[1], 10) : 0;
      if (idx >= 0 && idx <= 999) beforeMap.set(idx, im);
    } else if (afterMatch) {
      const idx = afterMatch[1] ? parseInt(afterMatch[1], 10) : 0;
      if (idx >= 0 && idx <= 999) afterMap.set(idx, im);
    } else {
      unpaired.push(im);
    }
  }
  const allIndices = new Set([...beforeMap.keys(), ...afterMap.keys()]);
  const pairs: ImagePairEntry[] = [];
  for (const idx of [...allIndices].sort((a, b) => a - b)) {
    pairs.push({ index: idx, before: beforeMap.get(idx) ?? null, after: afterMap.get(idx) ?? null });
  }
  let nextIndex = pairs.length > 0 ? Math.max(...pairs.map((p) => p.index)) + 1 : 0;
  for (const im of unpaired) pairs.push({ index: nextIndex++, before: null, after: im });
  return { pairs, heroImage, productImages };
}

// ---------------------------------------------------------------------------
// parseCompanyPhotoName
// ---------------------------------------------------------------------------

describe('parseCompanyPhotoName', () => {
  it('parses the canonical company examples (A = after, B = before)', () => {
    expect(parseCompanyPhotoName('26-76 Kitchen 1A.jpg')).toEqual({ scopeKey: 'kitchen', index: 1, side: 'after' });
    expect(parseCompanyPhotoName('26-76 Kitchen 1B.jpg')).toEqual({ scopeKey: 'kitchen', index: 1, side: 'before' });
  });

  it.each([
    ['26-76 kitchen 1a.jpg'],
    ['26-76 KITCHEN 1A.JPG'],
    ['26-76  Kitchen   1A.jpg'],
    ['26-76_Kitchen-1A.jpg'],
    ['26-76-kitchen_1a.png'],
    ['26-76 Kitchen 1 A.jpg'],
    ['26-76 Kitchen1A.jpg'],
    ['26-76 Kitchen - 1A.jpeg'],
  ])('accepts case / whitespace / separator variation %s', (name) => {
    expect(parseCompanyPhotoName(name)).toEqual({ scopeKey: 'kitchen', index: 1, side: 'after' });
  });

  it('keeps multi-word scopes and normalises their separators', () => {
    expect(parseCompanyPhotoName('26-76 Master  Bath_Room 12B.jpg')).toEqual({
      scopeKey: 'master bath room', index: 12, side: 'before',
    });
  });

  it('accepts a PO containing letters', () => {
    expect(parseCompanyPhotoName('26-A76 Kitchen 2A.jpg')).toEqual({ scopeKey: 'kitchen', index: 2, side: 'after' });
    expect(parseCompanyPhotoName('25-76b Kitchen 2B.jpg')).toEqual({ scopeKey: 'kitchen', index: 2, side: 'before' });
  });

  it('accepts a name without scope', () => {
    expect(parseCompanyPhotoName('26-76 1A.jpg')).toEqual({ scopeKey: '', index: 1, side: 'after' });
  });

  it('accepts Chinese scope names', () => {
    expect(parseCompanyPhotoName('26-76 厨房 3B.jpg')).toEqual({ scopeKey: '厨房', index: 3, side: 'before' });
  });

  it('reports an unknown suffix letter as side=null', () => {
    expect(parseCompanyPhotoName('26-76 Kitchen 1C.jpg')).toEqual({ scopeKey: 'kitchen', index: 1, side: null });
  });

  it('returns N as written (range checked by the pairing code)', () => {
    expect(parseCompanyPhotoName('26-76 Kitchen 0A.jpg')?.index).toBe(0);
    expect(parseCompanyPhotoName('26-76 Kitchen 1000A.jpg')?.index).toBe(1000);
    expect(parseCompanyPhotoName('26-76 Kitchen 007B.jpg')?.index).toBe(7);
  });

  it.each([
    'before-1.jpg', 'after 2.jpg', 'before.jpg', 'hero.jpg', 'product-1.jpg', 'notes.txt',
    'IMG_2024-12 Kitchen 3a.jpg',   // must start with YY-PO
    '2026-76 Kitchen 1A.jpg',       // 4-digit year
    '6-76 Kitchen 1A.jpg',          // 1-digit year
    '26-761A.jpg',                  // no separator after PO
    '26-76 Kitchen.jpg',            // no N + letter
    '26-76 Kitchen 1.jpg',          // no letter
    '26-76 Kitchen 1AB.jpg',        // two letters
    'Kitchen 26-76 1A.jpg',         // PO not at the start
    'kitchen-island.png',
  ])('does not match non-company name %s', (name) => {
    expect(parseCompanyPhotoName(name)).toBeNull();
  });

  it('normaliseScope collapses separators and lowercases', () => {
    expect(normaliseScope('  Master__Bath - Room ')).toBe('master bath room');
  });
});

// ---------------------------------------------------------------------------
// pairImages — legacy regression
// ---------------------------------------------------------------------------

describe('pairImages — legacy naming is unchanged', () => {
  const corpora: Record<string, string[]> = {
    'numbered pairs': ['before-1.jpg', 'after-1.jpg', 'before-2.jpg', 'after-2.jpg'],
    'space separator + case': ['Before 1.JPG', 'After 1.png', 'BEFORE-3.jpg'],
    'unindexed pair 0': ['before.jpg', 'after.jpg', 'before-2.jpg', 'after-2.jpg'],
    'hero + products + standalone': ['hero.jpg', 'product-1.jpg', 'product 3.jpg', 'exterior.jpg', 'after-1.jpg', 'island-detail.png'],
    'duplicates (last wins)': ['after-1.jpg', 'after 1.png', 'before-1.jpg'],
    'out of range dropped': ['before-1000.jpg', 'after-1000.jpg', 'product-0.jpg', 'product-1000.jpg', 'after-5.jpg'],
    'only standalone': ['a.jpg', 'b.jpg', 'c.webp'],
    'before only / after only': ['before-4.jpg', 'after-7.jpg'],
    'names that look numeric': ['IMG_2024-12 Kitchen 3a.jpg', '2026-76 Kitchen 1A.jpg', '6-76 Kitchen 1A.jpg'],
  };

  for (const [label, names] of Object.entries(corpora)) {
    it(`matches the pre-change implementation: ${label}`, () => {
      const images = pathsOf(names);
      const actual = pairImages(images);
      const expected = legacyPairImages(images);
      expect(view(actual.pairs)).toEqual(view(expected.pairs));
      expect(actual.heroImage?.path ?? null).toBe(expected.heroImage?.path ?? null);
      expect([...actual.productImages.entries()].map(([k, v]) => [k, v.path]))
        .toEqual([...expected.productImages.entries()].map(([k, v]) => [k, v.path]));
    });
  }
});

// ---------------------------------------------------------------------------
// pairImages — company naming
// ---------------------------------------------------------------------------

describe('pairImages — company naming "YY-PO scope NA/B"', () => {
  it('pairs A (after) with B (before) by N', () => {
    const { pairs } = pairImages(pathsOf([
      '26-76 Kitchen 1A.jpg', '26-76 Kitchen 1B.jpg', '26-76 Kitchen 2B.jpg', '26-76 Kitchen 2A.jpg',
    ]));
    expect(view(pairs)).toEqual([
      [0, 'P/26-76 Kitchen 1B.jpg', 'P/26-76 Kitchen 1A.jpg'],
      [1, 'P/26-76 Kitchen 2B.jpg', 'P/26-76 Kitchen 2A.jpg'],
    ]);
  });

  it('pairs across case / whitespace / separator / extension variations', () => {
    const { pairs } = pairImages(pathsOf(['26-76  Kitchen   1A.JPG', '26-76_kitchen-1b.png']));
    expect(view(pairs)).toEqual([[0, 'P/26-76_kitchen-1b.png', 'P/26-76  Kitchen   1A.JPG']]);
  });

  it('A without B → after-only pair; B without A → before-only pair', () => {
    const { pairs } = pairImages(pathsOf(['26-76 Kitchen 1A.jpg', '26-76 Kitchen 2B.jpg']));
    expect(view(pairs)).toEqual([
      [0, null, 'P/26-76 Kitchen 1A.jpg'],
      [1, 'P/26-76 Kitchen 2B.jpg', null],
    ]);
  });

  it('same N in two scopes does not collide; order = scope first-seen, then N', () => {
    const { pairs } = pairImages(pathsOf([
      '26-76 Kitchen 2A.jpg',
      '26-76 Bathroom 1A.jpg',
      '26-76 Kitchen 1A.jpg',
      '26-76 Bathroom 1B.jpg',
      '26-76 Kitchen 1B.jpg',
    ]));
    expect(view(pairs)).toEqual([
      [0, 'P/26-76 Kitchen 1B.jpg', 'P/26-76 Kitchen 1A.jpg'],
      [1, null, 'P/26-76 Kitchen 2A.jpg'],
      [2, 'P/26-76 Bathroom 1B.jpg', 'P/26-76 Bathroom 1A.jpg'],
    ]);
  });

  it('treats scope case / separators as the same scope', () => {
    const { pairs } = pairImages(pathsOf(['26-76 Master Bath 1A.jpg', '26-76 master_bath 1B.jpg']));
    expect(pairs).toHaveLength(1);
    expect(view(pairs)[0]).toEqual([0, 'P/26-76 master_bath 1B.jpg', 'P/26-76 Master Bath 1A.jpg']);
  });

  it('mixed legacy + company names: legacy pairs keep index N, company pairs follow, standalone last', () => {
    const { pairs, heroImage, productImages } = pairImages(pathsOf([
      'hero.jpg',
      '26-76 Kitchen 1A.jpg',
      'before-1.jpg',
      'exterior.jpg',
      'after-1.jpg',
      'product-1.jpg',
      '26-76 Kitchen 1B.jpg',
      'after-3.jpg',
    ]));
    expect(heroImage?.path).toBe('P/hero.jpg');
    expect([...productImages.keys()]).toEqual([1]);
    expect(view(pairs)).toEqual([
      [1, 'P/before-1.jpg', 'P/after-1.jpg'],
      [3, null, 'P/after-3.jpg'],
      [4, 'P/26-76 Kitchen 1B.jpg', 'P/26-76 Kitchen 1A.jpg'],
      [5, null, 'P/exterior.jpg'],
    ]);
  });

  it('indices are unique across all pairs', () => {
    const { pairs } = pairImages(pathsOf([
      'before.jpg', 'after-2.jpg', '26-76 Kitchen 2A.jpg', '26-76 Bath 2A.jpg', '26-76 2B.jpg', 'x.jpg', 'y.jpg',
    ]));
    const indices = pairs.map((p) => p.index);
    expect(new Set(indices).size).toBe(indices.length);
  });

  it('duplicate scope+N+side: the LAST file in ZIP order wins (same as legacy)', () => {
    const { pairs } = pairImages(pathsOf(['26-76 Kitchen 1A.jpg', '26-76 kitchen 1a.png', '26-76 Kitchen 1B.jpg']));
    expect(view(pairs)).toEqual([[0, 'P/26-76 Kitchen 1B.jpg', 'P/26-76 kitchen 1a.png']]);
  });

  it('unknown suffix (C) becomes a standalone after-only image', () => {
    const { pairs } = pairImages(pathsOf(['26-76 Kitchen 1A.jpg', '26-76 Kitchen 1C.jpg']));
    expect(view(pairs)).toEqual([
      [0, null, 'P/26-76 Kitchen 1A.jpg'],
      [1, null, 'P/26-76 Kitchen 1C.jpg'],
    ]);
  });

  it('N = 0 is accepted; N > 999 is dropped (same limit as before-N)', () => {
    const { pairs } = pairImages(pathsOf(['26-76 Kitchen 0A.jpg', '26-76 Kitchen 0B.jpg', '26-76 Kitchen 1000A.jpg']));
    expect(view(pairs)).toEqual([[0, 'P/26-76 Kitchen 0B.jpg', 'P/26-76 Kitchen 0A.jpg']]);
  });

  it('PO with letters and no-scope names pair normally', () => {
    const { pairs } = pairImages(pathsOf(['26-A76 1A.jpg', '26-A76 1B.jpg']));
    expect(view(pairs)).toEqual([[0, 'P/26-A76 1B.jpg', 'P/26-A76 1A.jpg']]);
  });

  it('Chinese scopes pair and stay separate from Latin scopes', () => {
    const { pairs } = pairImages(pathsOf(['26-76 厨房 1A.jpg', '26-76 厨房 1B.jpg', '26-76 卫生间 1A.jpg']));
    expect(view(pairs)).toEqual([
      [0, 'P/26-76 厨房 1B.jpg', 'P/26-76 厨房 1A.jpg'],
      [1, null, 'P/26-76 卫生间 1A.jpg'],
    ]);
  });
});

// ---------------------------------------------------------------------------
// parseZip / parseZipStandalone end-to-end
// ---------------------------------------------------------------------------

describe('parseZip / parseZipStandalone with company naming', () => {
  const JPG = new Uint8Array([0xff, 0xd8, 0xff, 0xd9]);
  const zip = zipSync({
    '26-76 Bathroom/26-76 Bathroom 1A.jpg': JPG,
    '26-76 Bathroom/26-76 Bathroom 1B.JPG': JPG,
    '26-76 Bathroom/26-76 Kitchen 1A.png': JPG,
    '26-76 Bathroom/hero.jpg': JPG,
    '26-76 Bathroom/notes.txt': new TextEncoder().encode('Burnaby ensuite'),
    '26-76 Bathroom/._26-76 Bathroom 1A.jpg': JPG,
    '26-76 Bathroom/.DS_Store': JPG,
    '26-76 Bathroom/spec.pdf': JPG,
    '26-76 Bathroom/todo.txt': JPG,
    '__MACOSX/26-76 Bathroom/._26-76 Bathroom 1B.JPG': JPG,
  });

  it('sites mode: pairs by scope + N, ignores non-images and ._ files', async () => {
    const parsed = await parseZip(zip);
    expect(parsed.totalImages).toBe(4);
    const project = parsed.sites[0].projects[0];
    expect(project.notes).toBe('Burnaby ensuite');
    expect(view(project.imagePairs)).toEqual([
      [0, '26-76 Bathroom/26-76 Bathroom 1B.JPG', '26-76 Bathroom/26-76 Bathroom 1A.jpg'],
      [1, null, '26-76 Bathroom/26-76 Kitchen 1A.png'],
    ]);
  });

  it('standalone mode: same pairing, hero kept', async () => {
    const parsed = await parseZipStandalone(zip);
    expect(parsed.projects).toHaveLength(1);
    expect(parsed.projects[0].heroImage?.path).toBe('26-76 Bathroom/hero.jpg');
    expect(parsed.projects[0].imagePairs).toHaveLength(2);
  });
});
