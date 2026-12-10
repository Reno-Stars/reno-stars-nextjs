import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { locales, defaultLocale } from '@/i18n/config';

// Some values inside the message catalogs are NOT prose — they are lookup keys
// that code feeds back into `t()`. Translating them breaks the lookup silently.
//
// This happened: messages/<locale>/siteVisit.json carries a `severity` field
// per checklist item, and SiteVisitChecklist does
//
//     severityLabel={item.severity ? t(`ui.${item.severity}`) : undefined}
//
// The machine-translation pass rendered the VALUES into each language —
// "blocker" -> 阻挡者, "high" -> 高的 — so the lookup became
// `siteVisit.ui.阻挡者`, missed, and every non-English visitor to
// /site-visit-checklist/ saw the raw key path printed mid-sentence. 13 locales,
// 88 values, live and unnoticed.
//
// message-parity.test.ts cannot catch this: it compares KEY paths, and the keys
// were all present. The damage was in the values.
//
// So: these field names must be byte-identical to EN in every locale.
//
// The same failure hit messages/<locale>/process.json: every step tag carries an
// `icon` id that ProcessPage looks up as `stepIcons[tag.icon] || CheckSquare`.
// The MT pass turned "ruler" into 统治者 ("ruler" as in monarch), "quote" into
// 引用 ("citation"), etc., so on /workflow/ in those locales every tag silently
// fell back to the generic checkbox icon.

/** Per catalog: the field names whose VALUES are code identifiers, never prose. */
const ENUM_FIELDS_BY_FILE = {
  siteVisit: ['severity'],
  process: ['icon'],
} as const;

type File = keyof typeof ENUM_FIELDS_BY_FILE;
const FILES = Object.keys(ENUM_FIELDS_BY_FILE) as File[];

/**
 * Locales still carrying translated process.json icon ids. They are fixed in a
 * separate i18n PR (other-locale nav/buttons); that PR empties this list. Do NOT
 * add to it — a new entry means a regression.
 */
const KNOWN_BROKEN: Partial<Record<File, readonly string[]>> = {
  process: ['ja', 'ko', 'ar', 'ru', 'fr', 'hi'],
};

type Json = Record<string, unknown>;

/** Every (dotted path, value) pair whose final segment is an enum field. */
function enumEntries(file: File, node: unknown, path: string[] = []): [string, unknown][] {
  const fields: readonly string[] = ENUM_FIELDS_BY_FILE[file];
  if (Array.isArray(node)) {
    return node.flatMap((v, i) => enumEntries(file, v, [...path, String(i)]));
  }
  if (node && typeof node === 'object') {
    return Object.entries(node as Json).flatMap(([k, v]) =>
      fields.includes(k)
        ? [[[...path, k].join('.'), v] as [string, unknown]]
        : enumEntries(file, v, [...path, k]),
    );
  }
  return [];
}

const read = (locale: string, file: string): Json =>
  JSON.parse(readFileSync(`messages/${locale}/${file}.json`, 'utf8'));

describe('enum values are never translated', () => {
  it.each(FILES)('%s.json — EN actually contains enum fields to guard', (file) => {
    // Without this, a rename of `severity` would make every check below pass
    // by finding nothing, which is the failure mode this test exists to stop.
    const entries = enumEntries(file, read(defaultLocale, file));
    expect(entries.length).toBeGreaterThan(0);
    for (const [, value] of entries) {
      expect(typeof value).toBe('string');
      expect(value as string).toMatch(/^[a-z][A-Za-z0-9_]*$/);
    }
  });

  const OTHERS = locales.filter((l) => l !== defaultLocale);

  it.each(
    OTHERS.flatMap((l) =>
      FILES.filter((f) => !(KNOWN_BROKEN[f] ?? []).includes(l)).map((f) => [l, f] as const),
    ),
  )(
    '%s/%s.json keeps EN enum values verbatim',
    (locale, file) => {
      const en = new Map(enumEntries(file, read(defaultLocale, file)));
      const mine = new Map(enumEntries(file, read(locale, file)));

      const translated = [...en.entries()]
        .filter(([p, v]) => mine.has(p) && mine.get(p) !== v)
        .map(([p, v]) => `${p}: expected ${JSON.stringify(v)}, found ${JSON.stringify(mine.get(p))}`);

      expect(
        translated,
        `${locale}/${file}.json has translated values that are code lookup keys. ` +
          `Restore the EN spelling — the UI uses them as lookup keys ` +
          `(t(\`ui.\${severity}\`), stepIcons[tag.icon]), so a translated value breaks the lookup.`,
      ).toEqual([]);
    },
  );
});
