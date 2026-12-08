import { isTestA } from '@/lib/seo/test-a';

/**
 * Vancouver core-keyword consolidation, batch 1 (2026-12-08; Ryan 12-07,
 * reviewed by Captain). One main page per core query; the pages that used to
 * compete with it get a title/H1 that says what they actually are.
 *
 *   kitchen renovation vancouver      → /en/services/kitchen/ (unchanged)
 *   bathroom renovation vancouver     → /en/services/bathroom/vancouver/
 *   whole house renovation vancouver  → /en/services/whole-house/vancouver/
 *
 * PER-PAGE overrides only, keyed by exact locale + service (+ city). The shared
 * templates (`areas.serviceInArea`, `metadata.serviceLocation.*`,
 * buildServiceTitle) are deliberately untouched: TEST A's 14 pages use them and
 * must stay byte-identical (lib/seo/test-a.ts). No entry here may be a TEST A
 * page — tests/unit/seo/vancouver-consolidation.test.ts enforces it.
 *
 * No prices in any title (DI-15 would strip them anyway).
 */

/** `${locale}/services/${service}/${city}` → service×city page `<title>`. */
const COMBO_TITLE: Readonly<Record<string, string>> = {
  'en/services/kitchen/vancouver': 'Vancouver Kitchen Renovation Projects | Reno Stars',
  'zh/services/kitchen/vancouver': '温哥华厨房装修案例 | Reno Stars',
  'zh-Hant/services/kitchen/vancouver': '溫哥華廚房裝修案例 | Reno Stars',
  'en/services/bathroom/vancouver': 'Bathroom Renovation Vancouver | Reno Stars',
  'zh/services/bathroom/vancouver': '温哥华浴室翻新 | Reno Stars',
  'zh-Hant/services/bathroom/vancouver': '溫哥華浴室翻新 | Reno Stars',
  'en/services/whole-house/vancouver': 'Whole House Renovation Vancouver | Reno Stars',
};

/** `${locale}/services/${service}/${city}` → service×city page `<h1>`. */
const COMBO_H1: Readonly<Record<string, string>> = {
  'en/services/kitchen/vancouver': 'Vancouver Kitchen Renovation Projects',
  'zh/services/kitchen/vancouver': '温哥华厨房装修案例',
  'zh-Hant/services/kitchen/vancouver': '溫哥華廚房裝修案例',
  'zh/services/bathroom/vancouver': '温哥华卫浴装修',
  'zh-Hant/services/bathroom/vancouver': '溫哥華衛浴裝修',
  'zh/services/whole-house/vancouver': '温哥华全屋装修',
  'zh-Hant/services/whole-house/vancouver': '溫哥華全屋裝修',
};

/** `${locale}/services/${service}` → service hub `<title>` (Metro Vancouver overview). */
const SERVICE_TITLE: Readonly<Record<string, string>> = {
  'en/services/bathroom': 'Metro Vancouver Bathroom Renovations | Reno Stars',
  'zh/services/bathroom': '大温地区卫浴装修 — 最长3年保修 | Reno Stars',
  'zh-Hant/services/bathroom': '大溫地區衛浴裝修 — 最長3年保固 | Reno Stars',
  'en/services/whole-house': 'Metro Vancouver Whole House Renovations | Reno Stars',
  'zh/services/whole-house': '大温地区全屋装修 — 最长3年保修 | Reno Stars',
  'zh-Hant/services/whole-house': '大溫地區全屋裝修 — 最長3年保固 | Reno Stars',
};

const comboKey = (locale: string, serviceSlug: string, citySlug: string) =>
  `${locale}/services/${serviceSlug}/${citySlug}`;

function comboLookup(table: Readonly<Record<string, string>>, locale: string, serviceSlug: string, citySlug: string) {
  // Belt and braces: a TEST A page never takes an override, even if one were added by mistake.
  if (isTestA(locale, serviceSlug, citySlug)) return undefined;
  return table[comboKey(locale, serviceSlug, citySlug)];
}

export function getComboTitleOverride(locale: string, serviceSlug: string, citySlug: string): string | undefined {
  return comboLookup(COMBO_TITLE, locale, serviceSlug, citySlug);
}

export function getComboH1Override(locale: string, serviceSlug: string, citySlug: string): string | undefined {
  return comboLookup(COMBO_H1, locale, serviceSlug, citySlug);
}

export function getServiceTitleOverride(locale: string, serviceSlug: string): string | undefined {
  return SERVICE_TITLE[`${locale}/services/${serviceSlug}`];
}

/** Exposed for tests only. */
export const VANCOUVER_CONSOLIDATION_KEYS = {
  comboTitle: Object.keys(COMBO_TITLE),
  comboH1: Object.keys(COMBO_H1),
  serviceTitle: Object.keys(SERVICE_TITLE),
} as const;
