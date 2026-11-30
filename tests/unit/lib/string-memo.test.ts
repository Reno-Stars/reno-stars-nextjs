import { describe, it, expect, vi } from 'vitest';
import { createStringMemo } from '@/lib/string-memo';
import { stripPriceDeep, stripPriceCopy, stripPriceTitle } from '@/lib/seo/strip-price-copy';
import { stripPrices } from '@/lib/projects/strip-prices';

describe('createStringMemo', () => {
  it('runs the transform once per distinct input', () => {
    const fn = vi.fn((s: string) => s.toUpperCase());
    const memo = createStringMemo(fn, 1000);
    expect(memo('abc')).toBe('ABC');
    expect(memo('abc')).toBe('ABC');
    expect(memo('xyz')).toBe('XYZ');
    expect(fn).toHaveBeenCalledTimes(2);
  });

  it('remembers undefined results', () => {
    const fn = vi.fn(() => undefined);
    const memo = createStringMemo(fn, 1000);
    expect(memo('a')).toBeUndefined();
    expect(memo('a')).toBeUndefined();
    expect(fn).toHaveBeenCalledTimes(1);
  });

  it('never stores the empty string (computed directly)', () => {
    const fn = vi.fn((s: string) => s);
    const memo = createStringMemo(fn, 1000);
    memo(''); memo('');
    expect(fn).toHaveBeenCalledTimes(2);
    expect(memo.size()).toBe(0);
  });

  it('stays within its character budget by dropping and refilling', () => {
    const memo = createStringMemo((s: string) => s, 10);
    memo('aaaa'); memo('bbbb');
    expect(memo.size()).toBe(8);
    memo('cccc'); // 12 > 10: cleared, then holds only this one
    expect(memo.size()).toBe(4);
    memo('x'.repeat(50)); // larger than the whole budget: computed, not stored
    expect(memo.size()).toBe(4);
  });

  it('counts a changed output against the budget', () => {
    const memo = createStringMemo((s: string) => s + s, 1000);
    memo('abc');
    expect(memo.size()).toBe(9);
  });
});

describe('memoized price filters return exactly what the uncached filters return', () => {
  const samples = [
    'Kitchen renovations in Burnaby typically run $30,000–$40,000 and take 4-8 weeks.',
    'We carry $5M CGL liability insurance. Free quotes.',
    'BC Hydro offers rebates up to $3,000 for heat pumps.',
    '厨房翻新费用约 3 万至 5 万加元，工期 4-6 周。',
    '## Cost\n\n- Small bath: $15,000\n- Large bath: $35,000\n\nAsk for a quote.',
    'No prices here at all.',
  ];

  it('stripPriceDeep leaves: first and repeat calls agree with the direct transforms', () => {
    for (const s of samples) {
      const direct = stripPriceCopy(s);
      expect(stripPriceDeep(s)).toBe(direct);
      expect(stripPriceDeep(s)).toBe(direct);
      const title = stripPriceTitle(s);
      expect(stripPriceDeep(s, 'title')).toBe(title);
      expect(stripPriceDeep(s, 'title')).toBe(title);
    }
  });

  it('stripPriceDeep objects are equal on repeat calls (fresh input objects, as from JSON.parse)', () => {
    const row = () => ({ title: { en: 'Bathroom — from $15,000', zh: '浴室 1.5 万加元起' }, content: { en: samples[0], zh: samples[3] }, budget_range: '$25,000 - $30,000' });
    const a = stripPriceDeep(row());
    const b = stripPriceDeep(row());
    expect(b).toEqual(a);
    expect(a.budget_range).toBeUndefined();
  });

  it('project stripPrices is stable across repeat calls', () => {
    for (const s of samples) expect(stripPrices(s)).toBe(stripPrices(s));
    expect(stripPrices(samples[5])).toBe(samples[5]);
  });
});
