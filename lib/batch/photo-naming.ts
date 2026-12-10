/**
 * Company photo naming convention for batch ZIP uploads.
 *
 *   "YY-PO <scope> <N><A|B>.<ext>"   e.g. "26-76 Kitchen 1A.jpg"
 *
 * - YY    = 2-digit year
 * - PO    = purchase-order number (letters/digits) — INTERNAL, must never reach
 *           a public URL or public text
 * - scope = free text (may be empty / multi-word / non-Latin), e.g. "Kitchen"
 * - N     = pair number (digits; 0–999 accepted, same limit as before-N/after-N)
 * - A     = after (施工后), B = before (施工前). Any other single letter is
 *           recognised as company naming with an unknown side.
 *
 * Case-insensitive. Separators between tokens may be spaces, "_" or "-".
 * The name must START with "YY-PO" followed by a separator, so legacy names
 * (before-1, hero, product-2, IMG_2024-12 Kitchen 3a …) never match.
 *
 * Pure functions only — imported by both the browser extractor and unit tests.
 */

export type PhotoSide = 'before' | 'after';

export interface CompanyPhotoName {
  /** Normalised scope used for pairing: lowercase, separators collapsed to one space ('' if none) */
  scopeKey: string;
  /** Pair number N as written (range is checked by the caller) */
  index: number;
  /** 'after' for A, 'before' for B, null for any other letter */
  side: PhotoSide | null;
}

/**
 * ^YY-PO <sep> [scope <sep?>] N <spaces?> LETTER$
 * PO must be followed by at least one separator so "26-761A" is rejected.
 */
const COMPANY_NAME_RE = /^\d{2}-[a-z0-9]+[\s_-]+(?:(.*?)[\s_-]*)?(\d+)\s*([a-z])$/i;

/** Leading "YY-PO" token (plus trailing separators) of a name or slug. */
const PO_PREFIX_RE = /^\d{2}-[a-z0-9]+(?:[\s_-]+|$)/i;

function stripExtension(basename: string): string {
  return basename.replace(/\.[^.]+$/, '');
}

/** Normalise free text for pairing: lowercase, collapse runs of space/_/- into one space. */
export function normaliseScope(scope: string): string {
  return scope.toLowerCase().replace(/[\s_-]+/g, ' ').trim();
}

/**
 * Parse a file basename (with or without extension) in the company format.
 * Returns null when the name is not company-format.
 */
export function parseCompanyPhotoName(basename: string): CompanyPhotoName | null {
  const match = stripExtension(basename).trim().match(COMPANY_NAME_RE);
  if (!match) return null;
  const [, rawScope = '', rawIndex, letter] = match;
  const lower = letter.toLowerCase();
  return {
    scopeKey: normaliseScope(rawScope),
    index: parseInt(rawIndex, 10),
    side: lower === 'a' ? 'after' : lower === 'b' ? 'before' : null,
  };
}

/** Remove a leading "YY-PO" token (and the separators after it). */
export function stripPoPrefix(name: string): string {
  return name.replace(PO_PREFIX_RE, '');
}

/**
 * Folder name as it may appear in AI prompts, fallback titles and slugs:
 * leading "YY-PO" removed and whitespace trimmed ("26-76 Kitchen" → "Kitchen").
 * Returns '' when nothing is left ("26-76") — callers supply their own default.
 * Raw folder names stay untouched everywhere else (notes/products lookup keys,
 * service detection, admin error messages).
 */
export function publicFolderName(folderName: string): string {
  return stripPoPrefix(folderName.trim()).trim();
}

/** ASCII slug fragment: lowercase, non-alphanumerics → single "-", trimmed. */
function toKeyFragment(text: string): string {
  return text.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
}

/**
 * Build the human-readable stem of an S3 key (everything before the
 * timestamp/random/sequence suffix) for an image at `imagePath`.
 *
 * - Company-format names never use the raw filename: the stem is built from
 *   scope + before/after + N only (unknown side → "photo").
 * - Any other name keeps the legacy sanitisation, but a leading "YY-PO" token
 *   is removed first so a stray PO can't reach the URL.
 * - The slug prefix (derived from the folder name) also has a leading
 *   "YY-PO" token removed.
 */
export function buildKeyStem(slugPrefix: string, imagePath: string): string {
  const prefix = stripPoPrefix(slugPrefix).replace(/^-+/, '') || 'batch';
  const basename = stripExtension(imagePath.split('/').pop() ?? '');
  const company = parseCompanyPhotoName(basename);
  if (company) {
    const parts = [prefix, toKeyFragment(company.scopeKey), company.side ?? 'photo', String(company.index)];
    return parts.filter(Boolean).join('-');
  }
  const legacy = stripPoPrefix(basename) || 'img';
  const safeBasename = legacy.replace(/[^a-z0-9-]/gi, '-').toLowerCase();
  return `${prefix}-${safeBasename}`;
}
