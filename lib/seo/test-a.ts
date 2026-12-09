import { TEST_A_FROZEN_LASTMOD } from '@/lib/sitemap/lastmod-overrides';

/**
 * SEO TEST A — the 14 /en/ service×city pages of the running experiment.
 *
 * ONE source: the keys of TEST_A_FROZEN_LASTMOD (lib/sitemap/lastmod-overrides.ts),
 * which already freezes their sitemap <lastmod>. Any change that would alter
 * page output (e.g. the DI-15 price removal) must leave these pages on the
 * ORIGINAL code path, byte-identical, until the test is read out.
 */
export const TEST_A_KEYS: readonly string[] = Object.keys(TEST_A_FROZEN_LASTMOD);

const TEST_A = new Set(TEST_A_KEYS);

/** True for `${locale}/services/${service}/${city}` of a TEST A page (en only). */
export function isTestA(locale: string, serviceSlug: string, citySlug: string): boolean {
  return TEST_A.has(`${locale}/services/${serviceSlug}/${citySlug}`);
}

/** `/en/services/kitchen/richmond/` → true for a TEST A page (leading/trailing slashes ignored). */
export function isTestAPath(pathname: string | null | undefined): boolean {
  if (!pathname) return false;
  return TEST_A.has(pathname.replace(/^\/+|\/+$/g, ''));
}

/**
 * The company facts the TEST A pages showed when the test started. The
 * 2026-12-08 fact corrections moved them everywhere else (700+ → 900+ projects,
 * founded 2020 → 2021); these 14 pages keep the old values — footer stat and
 * JSON-LD foundingDate — so their HTML stays byte-identical until the test is
 * read out. Applied by app/[locale]/layout.tsx via isTestAPath().
 */
export const TEST_A_FROZEN_FACTS = {
  projectsCompleted: '700+',
  companyFoundingYear: 2020,
} as const;

/**
 * The company object with the two frozen facts swapped back in place, so the
 * serialized props of a TEST A page keep their old values AND key order. Used by
 * the [locale] layout (Navbar/Footer) and the service×city page (its own client
 * props) — both copies land in the page's flight payload.
 */
export function withTestAFrozenFacts<T extends { foundingYear: number; projectsCompleted: string }>(company: T): T {
  return {
    ...company,
    foundingYear: TEST_A_FROZEN_FACTS.companyFoundingYear,
    projectsCompleted: TEST_A_FROZEN_FACTS.projectsCompleted,
  };
}
