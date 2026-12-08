import { describe, it, expect } from 'vitest';
import {
  getComboTitleOverride,
  getComboH1Override,
  getServiceTitleOverride,
  VANCOUVER_CONSOLIDATION_KEYS,
} from '@/lib/seo/vancouver-consolidation';
import { TEST_A_KEYS } from '@/lib/seo/test-a';
import { stripPriceTitle } from '@/lib/seo/strip-price-copy';

const split = (key: string) => {
  const [locale, , service, city] = key.split('/');
  return { locale, service, city };
};

describe('Vancouver consolidation — TEST A stays untouched', () => {
  it('has exactly the 14 TEST A pages', () => {
    expect(TEST_A_KEYS).toHaveLength(14);
  });

  it.each(TEST_A_KEYS)('%s: no title or H1 override (H1 stays the areas.serviceInArea template)', (key) => {
    const { locale, service, city } = split(key);
    expect(getComboTitleOverride(locale, service, city)).toBeUndefined();
    expect(getComboH1Override(locale, service, city)).toBeUndefined();
  });

  it('no override key is a TEST A page', () => {
    const testA = new Set(TEST_A_KEYS);
    for (const k of [...VANCOUVER_CONSOLIDATION_KEYS.comboTitle, ...VANCOUVER_CONSOLIDATION_KEYS.comboH1]) {
      expect(testA.has(k)).toBe(false);
    }
  });
});

describe('Vancouver consolidation — exact whitelist (request §4.1)', () => {
  it('service×city titles: #3, 5, 7, 9, 11, 13, 27 and nothing else', () => {
    expect(Object.fromEntries(VANCOUVER_CONSOLIDATION_KEYS.comboTitle.map((k) => {
      const { locale, service, city } = split(k);
      return [k, getComboTitleOverride(locale, service, city)];
    }))).toEqual({
      'en/services/kitchen/vancouver': 'Vancouver Kitchen Renovation Projects | Reno Stars',
      'zh/services/kitchen/vancouver': '温哥华厨房装修案例 | Reno Stars',
      'zh-Hant/services/kitchen/vancouver': '溫哥華廚房裝修案例 | Reno Stars',
      'en/services/bathroom/vancouver': 'Bathroom Renovation Vancouver | Reno Stars',
      'zh/services/bathroom/vancouver': '温哥华浴室翻新 | Reno Stars',
      'zh-Hant/services/bathroom/vancouver': '溫哥華浴室翻新 | Reno Stars',
      'en/services/whole-house/vancouver': 'Whole House Renovation Vancouver | Reno Stars',
    });
  });

  it('service×city H1s: #4, 6, 8, 12, 14, 30, 32 and nothing else', () => {
    expect(Object.fromEntries(VANCOUVER_CONSOLIDATION_KEYS.comboH1.map((k) => {
      const { locale, service, city } = split(k);
      return [k, getComboH1Override(locale, service, city)];
    }))).toEqual({
      'en/services/kitchen/vancouver': 'Vancouver Kitchen Renovation Projects',
      'zh/services/kitchen/vancouver': '温哥华厨房装修案例',
      'zh-Hant/services/kitchen/vancouver': '溫哥華廚房裝修案例',
      'zh/services/bathroom/vancouver': '温哥华卫浴装修',
      'zh-Hant/services/bathroom/vancouver': '溫哥華衛浴裝修',
      'zh/services/whole-house/vancouver': '温哥华全屋装修',
      'zh-Hant/services/whole-house/vancouver': '溫哥華全屋裝修',
    });
  });

  it('unlisted fields stay on their old source', () => {
    expect(getComboH1Override('en', 'bathroom', 'vancouver')).toBeUndefined(); // #10
    expect(getComboH1Override('en', 'whole-house', 'vancouver')).toBeUndefined(); // #28
    expect(getComboTitleOverride('zh', 'whole-house', 'vancouver')).toBeUndefined(); // #29
    expect(getComboTitleOverride('zh-Hant', 'whole-house', 'vancouver')).toBeUndefined(); // #31
    expect(getComboTitleOverride('en', 'kitchen', 'burnaby')).toBeUndefined();
    expect(getComboTitleOverride('ko', 'kitchen', 'vancouver')).toBeUndefined();
    expect(getServiceTitleOverride('en', 'kitchen')).toBeUndefined(); // #1
    expect(getServiceTitleOverride('zh', 'kitchen')).toBeUndefined();
    expect(getServiceTitleOverride('ja', 'bathroom')).toBeUndefined();
  });

  it('service hub titles: #15, 17, 19, 33, 35, 36', () => {
    expect(getServiceTitleOverride('en', 'bathroom')).toBe('Metro Vancouver Bathroom Renovations | Reno Stars');
    expect(getServiceTitleOverride('zh', 'bathroom')).toBe('大温地区卫浴装修 — 最长3年保修 | Reno Stars');
    expect(getServiceTitleOverride('zh-Hant', 'bathroom')).toBe('大溫地區衛浴裝修 — 最長3年保固 | Reno Stars');
    expect(getServiceTitleOverride('en', 'whole-house')).toBe('Metro Vancouver Whole House Renovations | Reno Stars');
    expect(getServiceTitleOverride('zh', 'whole-house')).toBe('大温地区全屋装修 — 最长3年保修 | Reno Stars');
    expect(getServiceTitleOverride('zh-Hant', 'whole-house')).toBe('大溫地區全屋裝修 — 最長3年保固 | Reno Stars');
    expect(VANCOUVER_CONSOLIDATION_KEYS.serviceTitle).toHaveLength(6);
  });

  it('every new title is price-free and survives the DI-15 filter unchanged', () => {
    const titles = [
      ...VANCOUVER_CONSOLIDATION_KEYS.comboTitle.map((k) => { const s = split(k); return getComboTitleOverride(s.locale, s.service, s.city)!; }),
      ...VANCOUVER_CONSOLIDATION_KEYS.serviceTitle.map((k) => { const [l, , s] = k.split('/'); return getServiceTitleOverride(l, s)!; }),
    ];
    for (const t of titles) {
      expect(t).not.toMatch(/\$|\d+\s*[Kk]\b/);
      expect(stripPriceTitle(t)).toBe(t);
      expect(t.length).toBeLessThanOrEqual(60);
    }
  });
});
