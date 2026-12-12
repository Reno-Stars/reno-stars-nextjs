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

/**
 * Shell-namespace strings whose 2026-12-12 B-class rewrite must not reach the
 * TEST A pages. `services` is a SHELL namespace, so `services.basement.*` is
 * serialized into every page's flight payload — the TEST A pages included —
 * even where nothing renders it. The award claim was removed everywhere else;
 * these 14 pages keep the old EN strings until the test is read out
 * (2027-02-04), then this map is deleted.
 */
export const TEST_A_FROZEN_MESSAGES: Readonly<Record<string, string>> = {
  'services.basement.description':
    'Convert your basement into functional living space. Ranked 3rd in Best of Vancouver.',
  'services.basement.longDescription':
    'Unlock the full potential of your home with our award-winning basement remodeling services. Whether you want a home theater, gym, guest suite, or home office, we transform underutilized basements into beautiful, functional living spaces.',
};

/**
 * The message tree with TEST_A_FROZEN_MESSAGES swapped back in place. Only the
 * objects on each frozen path are copied (spread keeps key order), so the
 * serialized payload carries the pre-change strings. A path that is absent from
 * `messages` (namespace not picked) is left absent.
 *
 * Identity matters: the layout's provider and the service×city page's
 * <ClientMessages> both serialize the same `services` namespace, and the RSC
 * flight serializer writes the second one as a back-reference
 * (`"$…:props:messages:services"`) only when it is the SAME object. So the
 * frozen copy of a namespace is memoized per source object — both call sites get
 * one object and the HTML stays byte-identical to main.
 */
export function withTestAFrozenMessages<T extends Record<string, unknown>>(messages: T): T {
  let out: Record<string, unknown> = messages;
  for (const ns of new Set(Object.keys(TEST_A_FROZEN_MESSAGES).map((p) => p.split('.')[0]))) {
    const src = messages[ns];
    if (!src || typeof src !== 'object') continue;
    out = { ...out, [ns]: frozenNamespace(ns, src as Record<string, unknown>) };
  }
  return out as T;
}

const frozenNamespaceCache = new WeakMap<object, Record<string, unknown>>();

function frozenNamespace(ns: string, src: Record<string, unknown>): Record<string, unknown> {
  const hit = frozenNamespaceCache.get(src);
  if (hit) return hit;
  let node = src;
  for (const [path, value] of Object.entries(TEST_A_FROZEN_MESSAGES)) {
    const [head, ...rest] = path.split('.');
    if (head === ns) node = setIfPresent(node, rest, value);
  }
  frozenNamespaceCache.set(src, node);
  return node;
}

function setIfPresent(node: Record<string, unknown>, keys: string[], value: string): Record<string, unknown> {
  const [head, ...rest] = keys;
  if (!(head in node)) return node;
  if (rest.length === 0) return { ...node, [head]: value };
  const child = node[head];
  if (!child || typeof child !== 'object') return node;
  return { ...node, [head]: setIfPresent(child as Record<string, unknown>, rest, value) };
}
