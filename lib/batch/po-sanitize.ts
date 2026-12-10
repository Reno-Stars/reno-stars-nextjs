/**
 * PO-number sanitising for AI-generated PUBLIC text (batch upload).
 *
 * The company "YY-PO" number (e.g. "26-76", "26-A76") and labelled purchase
 * orders ("PO-8171", "PO编号：8171") are INTERNAL. They may live in the
 * `poNumber` column only — never in a slug, title, description, SEO field or
 * image alt text.
 *
 * Three removal rules, applied in this order:
 *   1. Labelled PO ("PO 26-76", "PO#1234", "P.O. 1234", "purchase order 1234",
 *      「PO编号：PO-8171」「采购单号 1234」「订单号：1234」) — every field kind.
 *   2. Known tokens — the exact PO tokens of THIS upload (ZIP name, folder name,
 *      notes, AI-extracted poNumber) — every field kind.
 *   3. Generic bare YY-PO safety net (`NN-NNNN` / `NN-A76`) — titles, slugs and
 *      alt text ONLY. Long prose (descriptions, excerpts, challenge/solution,
 *      meta descriptions) is exempt because ranges such as "10-12" are common
 *      there; prose relies on rules 1 and 2.
 *
 * All bare-number rules are bounded so the token is never part of a longer
 * digit/hyphen chain (dates, phone numbers, "2026-2027"), is not preceded by
 * "$", and is not followed by a unit ("10-12 weeks", "15-20%", "24-48 hours").
 *
 * Pure functions only — no DB, no AI.
 */
import { formatSlug } from '@/lib/utils';
import type { ProjectDescription, SiteDescription } from '@/lib/ai/content-optimizer';

export type PoTextKind = 'title' | 'slug' | 'text';

export interface PoSanitizeOptions {
  /** Exact PO tokens of the current upload, see `collectPoTokens`. */
  knownTokens?: readonly string[];
}

// ---------------------------------------------------------------------------
// Patterns
// ---------------------------------------------------------------------------

/** Units after a number range mean "this is a quantity", never a PO. */
const UNIT_EN = String.raw`(?:years?|yrs?|months?|mos?|weeks?|wks?|days?|hours?|hrs?|minutes?|mins?|seconds?|secs?|sq\.?\s*f(?:ee)?t|sqft|square|ft|feet|foot|inch(?:es)?|mm|cm|km|metres?|meters?|lbs?|kg|pounds?|people|persons?|guests?|rooms?|pieces?|pcs|units?|storeys?|stories|floors?|percent|gallons?|amps?|volts?|watts?|years?-old)(?![A-Za-z])`;
const UNIT_SYM = String.raw`(?:%|"|'|″|′|°|周|天|个月|月|年|小时|分钟|平方|平米|尺|寸|英尺|英寸|万|千|元|人|间|层|件|套)`;
const NOT_UNIT = String.raw`(?!\s*(?:${UNIT_EN}|${UNIT_SYM}))`;

/** Token must not continue a longer number/word or be a price. */
const LEFT_BOUND = String.raw`(?<![A-Za-z0-9$.,\-/])`;
const RIGHT_BOUND = String.raw`(?![A-Za-z0-9]|[-.,/]\d)${NOT_UNIT}`;

/** Optional separator in front of a removed token, removed with it. */
const LEAD_SEP = String.raw`(?:\s*[-–—:：|#·,，]\s*|\s+)?`;

/** Bare YY-PO, generic form: 2 digits, hyphen, 2–5 digits or 1–2 letters + digits. */
const GENERIC_YY_PO = String.raw`\d{2}-(?:\d{2,5}|[A-Za-z]{1,2}\d{1,5})`;

/** Chinese / English PO labels. Chinese first so "PO编号" isn't read as "PO". */
const PO_LABEL = String.raw`(?:PO\s*(?:编号|号码|号)|采购(?:订)?单号|订单号|purchase\s+order(?:\s+(?:number|no\.?|#))?|(?<![A-Za-z])P\.?O\.?(?![A-Za-z])(?:\s*(?:number|num\.?|no\.?)(?![A-Za-z]))?)`;
/** Value after a label: optional inner "PO-", then something starting with a digit. */
const PO_VALUE = String.raw`(?:P\.?O\.?\s*[#:：-]?\s*)?[A-Za-z]{0,3}-?\d[\dA-Za-z]*(?:-[A-Za-z]{0,2}\d[\dA-Za-z]*)*`;
const LABELLED_PO = String.raw`${PO_LABEL}\s*[:：#\-–]?\s*#?\s*(${PO_VALUE})`;

const LABELLED_RE = () => new RegExp(LEAD_SEP + LABELLED_PO, 'gi');
const GENERIC_RE = () => new RegExp(LEAD_SEP + LEFT_BOUND + GENERIC_YY_PO + RIGHT_BOUND, 'g');

/** Leading YY-PO of a name (same shape as photo-naming's PO_PREFIX_RE, but the PO must contain a digit). */
const LEADING_YY_PO_RE = /^(\d{2}-(?=[a-z]*\d)[a-z0-9]+)(?=[\s_-]|$)/i;
const CN_LABEL_PREFIX_RE = /^(?:PO\s*(?:编号|号码|号)|采购(?:订)?单号|订单号)\s*[:：#]?\s*/i;
const YEAR_LIKE_RE = /^(?:19|20)\d{2}$/;

function escapeRegExp(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

// ---------------------------------------------------------------------------
// Token collection / PO field
// ---------------------------------------------------------------------------

/** Every labelled PO value in free text, e.g. "PO编号：PO-8171" → ["PO-8171", "8171"]. */
function labelledValues(text: string): string[] {
  const out: string[] = [];
  for (const m of text.matchAll(new RegExp(LABELLED_PO, 'gi'))) {
    const value = m[1].trim();
    out.push(value);
    const bare = value.replace(/^P\.?O\.?\s*[#:：-]?\s*/i, '');
    if (bare !== value) out.push(bare);
  }
  return out;
}

/** Leading YY-PO token of a ZIP/folder name: "26-76 Bathroom" → "26-76". */
export function leadingPoToken(name: string | null | undefined): string | null {
  const m = (name ?? '').trim().match(LEADING_YY_PO_RE);
  return m ? m[1] : null;
}

/**
 * Collect the exact PO tokens of one upload. `names` are ZIP/folder names
 * (leading YY-PO only), `notes` is notes.txt (labelled values, leading YY-PO of
 * each line and bounded bare YY-PO tokens), `poNumbers` are stored/AI values.
 * Year-like and very short values are dropped so "PO 2026" can't erase years.
 */
export function collectPoTokens(sources: {
  names?: (string | null | undefined)[];
  notes?: string | null;
  poNumbers?: (string | null | undefined)[];
}): string[] {
  const tokens: string[] = [];
  for (const name of sources.names ?? []) {
    const t = leadingPoToken(name);
    if (t) tokens.push(t);
  }
  const notes = sources.notes ?? '';
  if (notes) {
    tokens.push(...labelledValues(notes));
    for (const line of notes.split(/\r?\n/)) {
      const t = leadingPoToken(line);
      // "10-12 weeks" at the start of a notes line is a duration, not a PO
      if (t && new RegExp(`^${escapeRegExp(t)}${NOT_UNIT}`, 'i').test(line.trim())) tokens.push(t);
    }
    const generic = new RegExp(LEFT_BOUND + GENERIC_YY_PO + RIGHT_BOUND, 'g');
    for (const m of notes.matchAll(generic)) tokens.push(m[0]);
  }
  for (const po of sources.poNumbers ?? []) {
    const v = (po ?? '').trim();
    if (!v) continue;
    tokens.push(v);
    const lead = leadingPoToken(v);
    if (lead) tokens.push(lead);
    tokens.push(...labelledValues(v));
  }
  const seen = new Set<string>();
  return tokens.filter((t) => {
    const key = t.toLowerCase();
    if (t.length < 3 || !/\d/.test(t) || YEAR_LIKE_RE.test(t) || seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

/**
 * PO for the internal `poNumber` column, from a ZIP or folder name.
 *   "26-76 Bathroom" → "26-76", "26-A76 Kitchen" → "26-A76",
 *   "PO-8171" / "PO 12345" → unchanged, "Kitchen reno" / "2828-van" / "" → null.
 */
export function extractPoNumber(input: string | null | undefined): string | null {
  const s = (input ?? '').trim();
  if (!s) return null;
  const lead = leadingPoToken(s);
  if (lead) return lead;
  const whole = new RegExp(`^${LABELLED_PO}$`, 'i');
  if (whole.test(s)) return s.slice(0, 50);
  const labelled = s.match(new RegExp(LABELLED_PO, 'i'));
  if (labelled) return labelled[0].replace(CN_LABEL_PREFIX_RE, '').trim().slice(0, 50) || null;
  const generic = s.match(new RegExp(LEFT_BOUND + GENERIC_YY_PO + RIGHT_BOUND));
  return generic ? generic[0] : null;
}

/**
 * AI-extracted poNumber: kept as-is ("PO-2024-9203", "PO 12345"), except a
 * value that starts with a YY-PO token and carries more text is trimmed to the
 * token ("26-76 Bathroom" → "26-76").
 */
export function normalisePoNumber(value: string | null | undefined): string {
  const v = (value ?? '').trim();
  if (!v) return '';
  const lead = leadingPoToken(v);
  return (lead ?? v).slice(0, 50);
}

/**
 * Value for the internal `poNumber` column at save time:
 * AI-extracted PO (normalised) → first PO found in `names` (ZIP, folder) → null.
 */
export function resolvePoNumber(
  aiPoNumber: string | null | undefined,
  names: (string | null | undefined)[],
): string | null {
  const ai = normalisePoNumber(aiPoNumber);
  if (ai) return ai;
  for (const name of names) {
    const po = extractPoNumber(name);
    if (po) return po;
  }
  return null;
}

// ---------------------------------------------------------------------------
// Text / title stripping
// ---------------------------------------------------------------------------

function knownTokenRe(token: string): RegExp {
  return new RegExp(LEAD_SEP + LEFT_BOUND + escapeRegExp(token) + RIGHT_BOUND, 'gi');
}

const SEP_CHARS = String.raw`\s\-–—:：|#·,，`;

function tidy(text: string): string {
  return text
    .replace(/[([（【]\s*[)\]）】]/g, '')
    .replace(/[^\S\r\n]{2,}/g, ' ') // runs of horizontal whitespace incl. ideographic space
    .replace(/\s+([,.;!?，。；！？)\]）】])/g, '$1')
    .replace(/([([（【])\s+/g, '$1')
    .replace(/\s*[-–—:：|·]\s*(?=[|–—]\s)/g, ' ')
    .replace(new RegExp(`^[${SEP_CHARS}]+`), '')
    .replace(new RegExp(`[${SEP_CHARS}(（\\[【]+$`), '')
    .replace(/ {2,}/g, ' ')
    .trim();
}

// ---------------------------------------------------------------------------
// Slug stripping (segment based)
// ---------------------------------------------------------------------------

const SLUG_UNIT_RE = new RegExp(`^${UNIT_EN}$`, 'i');
const isNumeric = (seg: string | undefined) => !!seg && /^\d+$/.test(seg);
const hasDigit = (seg: string | undefined) => !!seg && /\d/.test(seg);

function removeRun(segs: string[], run: string[]): string[] {
  if (run.length === 0) return segs;
  const out: string[] = [];
  for (let i = 0; i < segs.length; ) {
    const matches = run.every((r, k) => segs[i + k] === r);
    const bounded = !isNumeric(segs[i - 1]) && !isNumeric(segs[i + run.length]);
    if (matches && bounded) {
      i += run.length;
      continue;
    }
    out.push(segs[i]);
    i++;
  }
  return out;
}

function removeLabelledSlug(segs: string[]): string[] {
  const out: string[] = [];
  for (let i = 0; i < segs.length; ) {
    if (/^po\d+$/.test(segs[i])) { i++; continue; }
    const isPo = segs[i] === 'po';
    const isPurchaseOrder = segs[i] === 'purchase' && segs[i + 1] === 'order';
    if ((isPo || isPurchaseOrder) && hasDigit(segs[i + (isPo ? 1 : 2)])) {
      i += isPo ? 1 : 2;
      while (hasDigit(segs[i])) i++;
      continue;
    }
    out.push(segs[i]);
    i++;
  }
  return out;
}

function removeGenericSlug(segs: string[]): string[] {
  const out: string[] = [];
  for (let i = 0; i < segs.length; ) {
    const a = segs[i];
    const b = segs[i + 1];
    const after = segs[i + 2];
    const isPair = /^\d{2}$/.test(a) && !!b && /^(?:\d{2,5}|[a-z]{1,2}\d{1,5})$/.test(b);
    const bounded = !isNumeric(segs[i - 1]) && !isNumeric(after) && !(after && SLUG_UNIT_RE.test(after));
    if (isPair && bounded) {
      i += 2;
      continue;
    }
    out.push(a);
    i++;
  }
  return out;
}

function stripSlug(slug: string, knownTokens: readonly string[]): string {
  let segs = formatSlug(slug).split('-').filter(Boolean);
  segs = removeLabelledSlug(segs);
  for (const token of knownTokens) {
    segs = removeRun(segs, formatSlug(token).split('-').filter(Boolean));
  }
  segs = removeGenericSlug(segs);
  return segs.join('-');
}

// ---------------------------------------------------------------------------
// Public API
// ---------------------------------------------------------------------------

/**
 * Remove PO numbers from one public string.
 *  - 'slug'  → hyphen segments removed, result is a valid slug (may be '').
 *  - 'title' → labelled + known + generic YY-PO removed, separators tidied.
 *  - 'text'  → labelled + known removed (no generic net), separators tidied.
 */
export function stripPoTokens(text: string, kind: PoTextKind, opts: PoSanitizeOptions = {}): string {
  if (!text) return text;
  const known = [...(opts.knownTokens ?? [])].sort((a, b) => b.length - a.length);
  if (kind === 'slug') return stripSlug(text, known);
  let s = text.replace(LABELLED_RE(), '');
  for (const token of known) s = s.replace(knownTokenRe(token), '');
  if (kind === 'title') s = s.replace(GENERIC_RE(), '');
  return s === text ? text : tidy(s);
}

/** Field → kind map; 'internal' fields are never touched (poNumber etc.). */
export type PoFieldPlan<T> = Record<keyof T, PoTextKind | 'internal'>;

/**
 * Return a copy of `data` with every public string field sanitised according
 * to `plan`. Internal fields are copied unchanged. Callers handle an empty
 * slug (see sanitizeProjectDescription / sanitizeSiteDescription).
 */
export function sanitizePublicFields<T extends object>(data: T, plan: PoFieldPlan<T>, opts: PoSanitizeOptions = {}): T {
  const out = { ...data } as Record<string, unknown>;
  for (const [key, kind] of Object.entries(plan) as [string, PoTextKind | 'internal'][]) {
    const value = out[key];
    if (kind === 'internal' || typeof value !== 'string') continue;
    out[key] = stripPoTokens(value, kind, opts);
  }
  return out as T;
}

/**
 * Alt texts for one before/after pair, built from the (already sanitised)
 * titles and stripped again so a PO can never reach an alt attribute.
 */
export function buildPairAltTexts(
  titles: { titleEn: string; titleZh: string },
  pair: { beforeUrl: string | null; afterUrl: string | null },
  pairIdx: number,
  opts: PoSanitizeOptions = {},
) {
  const en = stripPoTokens(titles.titleEn, 'title', opts);
  const zh = stripPoTokens(titles.titleZh, 'title', opts);
  const n = pairIdx + 1;
  return {
    beforeAltTextEn: pair.beforeUrl ? `${en} - Before ${n}` : null,
    beforeAltTextZh: pair.beforeUrl ? `${zh} - 改造前 ${n}` : null,
    afterAltTextEn: pair.afterUrl ? `${en} - After ${n}` : null,
    afterAltTextZh: pair.afterUrl ? `${zh} - 改造后 ${n}` : null,
  };
}

/** First candidate that is still a non-empty slug after PO stripping. */
export function sanitizeSlug(
  slug: string | null | undefined,
  fallbacks: (string | null | undefined)[],
  opts: PoSanitizeOptions = {},
): string {
  for (const candidate of [slug, ...fallbacks]) {
    if (!candidate) continue;
    const cleaned = stripPoTokens(formatSlug(candidate), 'slug', opts);
    if (cleaned) return cleaned;
  }
  return '';
}

// ---------------------------------------------------------------------------
// Field plans for the AI description schemas
// ---------------------------------------------------------------------------

/**
 * Every ProjectDescription field, classified. Typed as a full Record so adding
 * a schema field without classifying it is a type error.
 */
export const PROJECT_PO_PLAN: PoFieldPlan<ProjectDescription> = {
  serviceType: 'internal',
  slug: 'slug',
  titleEn: 'title',
  titleZh: 'title',
  locationCity: 'title',
  poNumber: 'internal',
  budgetRange: 'internal',
  durationEn: 'internal',
  durationZh: 'internal',
  spaceTypeEn: 'internal',
  descriptionEn: 'text',
  descriptionZh: 'text',
  challengeEn: 'text',
  challengeZh: 'text',
  solutionEn: 'text',
  solutionZh: 'text',
  badgeEn: 'title',
  badgeZh: 'title',
  excerptEn: 'text',
  excerptZh: 'text',
  metaTitleEn: 'title',
  metaTitleZh: 'title',
  metaDescriptionEn: 'text',
  metaDescriptionZh: 'text',
  focusKeywordEn: 'title',
  focusKeywordZh: 'title',
  seoKeywordsEn: 'title',
  seoKeywordsZh: 'title',
  selectedScopes: 'internal',
  detectedLanguage: 'internal',
};

/** Every SiteDescription field, classified (see PROJECT_PO_PLAN). */
export const SITE_PO_PLAN: PoFieldPlan<SiteDescription> = {
  slug: 'slug',
  titleEn: 'title',
  titleZh: 'title',
  locationCity: 'title',
  poNumber: 'internal',
  budgetRange: 'internal',
  durationEn: 'internal',
  durationZh: 'internal',
  spaceTypeEn: 'internal',
  descriptionEn: 'text',
  descriptionZh: 'text',
  badgeEn: 'title',
  badgeZh: 'title',
  excerptEn: 'text',
  excerptZh: 'text',
  metaTitleEn: 'title',
  metaTitleZh: 'title',
  metaDescriptionEn: 'text',
  metaDescriptionZh: 'text',
  focusKeywordEn: 'title',
  focusKeywordZh: 'title',
  seoKeywordsEn: 'title',
  seoKeywordsZh: 'title',
  detectedLanguage: 'internal',
};

type SanitizeOpts = PoSanitizeOptions & { slugFallbacks?: (string | null | undefined)[] };
/** AI output or the batch fallback object (which lacks some AI-only fields). */
type ProjectLike = Pick<ProjectDescription, 'slug' | 'titleEn'> & Partial<ProjectDescription>;
type SiteLike = Pick<SiteDescription, 'slug' | 'titleEn'> & Partial<SiteDescription>;

/**
 * Sanitise all public fields of a project description (AI or fallback).
 * Empty slug after cleaning → PO-free titleEn → caller fallbacks → serviceType → 'project'.
 */
export function sanitizeProjectDescription<T extends ProjectLike>(data: T, opts: SanitizeOpts = {}): T {
  const cleaned = sanitizePublicFields(data, PROJECT_PO_PLAN as unknown as PoFieldPlan<T>, opts);
  if (!cleaned.slug) {
    cleaned.slug = sanitizeSlug(cleaned.titleEn, [...(opts.slugFallbacks ?? []), cleaned.serviceType, 'project'], opts);
  }
  return cleaned;
}

/** Sanitise all public fields of a site description. Empty slug → titleEn → fallbacks → 'site'. */
export function sanitizeSiteDescription<T extends SiteLike>(data: T, opts: SanitizeOpts = {}): T {
  const cleaned = sanitizePublicFields(data, SITE_PO_PLAN as unknown as PoFieldPlan<T>, opts);
  if (!cleaned.slug) {
    cleaned.slug = sanitizeSlug(cleaned.titleEn, [...(opts.slugFallbacks ?? []), 'site'], opts);
  }
  return cleaned;
}
