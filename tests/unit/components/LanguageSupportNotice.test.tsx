import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { renderToStaticMarkup } from 'react-dom/server';
import { render, fireEvent, cleanup } from '@testing-library/react';
import { locales, hasNativeSupport } from '@/i18n/config';

// tests/setup.ts mocks useTranslations to the identity function (key => key)
// and useLocale() to 'en', so the rendered text is the message KEY and the
// locale is passed as a prop. Copy content is asserted against the message
// files directly below.
const {
  default: LanguageSupportNotice,
  LANG_NOTICE_HIDE_CSS,
  LANG_NOTICE_PREPAINT_SCRIPT,
  LANG_NOTICE_STORAGE_KEY,
  isLangNoticeDismissed,
} =
  await import('@/components/LanguageSupportNotice');

const ROOT = join(__dirname, '../../..');
const SUPPORTED = locales.filter(hasNativeSupport);
const NEEDS_NOTICE = locales.filter((loc) => !hasNativeSupport(loc));
const VARIANTS = ['bar', 'card'] as const;

const common = (loc: string): Record<string, unknown> =>
  JSON.parse(readFileSync(join(ROOT, `messages/${loc}/common.json`), 'utf8')).common;

describe('LanguageSupportNotice (CAP-64)', () => {
  it('shows on exactly the 11 agreed locales', () => {
    expect([...NEEDS_NOTICE].sort()).toEqual(['ar', 'es', 'fa', 'fr', 'hi', 'ja', 'ko', 'pa', 'ru', 'tl', 'vi']);
  });

  it.each(SUPPORTED.flatMap((loc) => VARIANTS.map((v) => [loc, v] as const)))(
    'renders nothing for %s (%s) — the team speaks it',
    (loc, variant) => {
      expect(renderToStaticMarkup(<LanguageSupportNotice locale={loc} variant={variant} />)).toBe('');
    },
  );

  it.each(NEEDS_NOTICE)('bar on %s: dismissible region with the notice text', (loc) => {
    const html = renderToStaticMarkup(<LanguageSupportNotice locale={loc} variant="bar" />);
    expect(html).toContain('id="rs-lang-notice"');
    expect(html).toContain('role="region"');
    expect(html).toContain('langNotice.text');
    expect(html).toContain('aria-label="langNotice.close"');
    // Not role=alert: it must not interrupt screen readers on every page.
    expect(html).not.toContain('role="alert"');
  });

  it.each(NEEDS_NOTICE)('card on %s: title, text and the three team languages', (loc) => {
    const html = renderToStaticMarkup(<LanguageSupportNotice locale={loc} variant="card" />);
    expect(html).toContain('langNotice.title');
    expect(html).toContain('langNotice.text');
    expect(html).toMatch(/<li lang="en"[^>]*>English<\/li>/);
    expect(html).toMatch(/<li lang="zh-Hans"[^>]*>普通话<\/li>/);
    expect(html).toMatch(/<li lang="yue-Hant"[^>]*>粵語<\/li>/);
    // The old negative-toned sentence is gone.
    expect(html).not.toContain('languageSupportNotice');
  });

  it('card accent uses borderInlineStart so it flips for fa/ar (RTL)', () => {
    const html = renderToStaticMarkup(<LanguageSupportNotice locale="fa" variant="card" />);
    expect(html).toContain('border-inline-start');
    expect(html).not.toMatch(/border-left/);
  });

  it('passes an extra className through to the card', () => {
    const html = renderToStaticMarkup(
      <LanguageSupportNotice locale="ko" variant="card" className="test-extra-marker" />,
    );
    expect(html).toContain('test-extra-marker');
  });

  it('hide rule targets the bar once <html data-ln-dismissed> is set', () => {
    expect(LANG_NOTICE_HIDE_CSS).toBe(
      'html[data-ln-dismissed] #rs-lang-notice{display:none}#main-content[data-ln-focus]:focus{outline:none}',
    );
  });

  it('pre-paint script remembers dismissal for 30 days under the versioned key', () => {
    expect(LANG_NOTICE_STORAGE_KEY).toBe('rs_lang_notice_v1');
    expect(LANG_NOTICE_PREPAINT_SCRIPT).toContain(`localStorage.getItem('${LANG_NOTICE_STORAGE_KEY}')`);
    expect(LANG_NOTICE_PREPAINT_SCRIPT).toContain(String(30 * 24 * 60 * 60 * 1000));
    expect(LANG_NOTICE_PREPAINT_SCRIPT).toContain("setAttribute('data-ln-dismissed','')");
    expect(LANG_NOTICE_PREPAINT_SCRIPT).toMatch(/^try\{[\s\S]*\}catch\(e\)\{\}$/);
  });
});

describe('langNotice copy (common namespace)', () => {
  it.each(NEEDS_NOTICE)('%s has hand-written title, text and close', (loc) => {
    const n = common(loc).langNotice as Record<string, string> | undefined;
    expect(n).toBeDefined();
    for (const key of ['title', 'text', 'close']) {
      expect(typeof n![key]).toBe('string');
      expect(n![key].trim().length).toBeGreaterThan(0);
      // Never English fallback or an untranslated key path.
      expect(n![key]).not.toMatch(/langNotice|Languages we speak|machine-translated/);
    }
    expect(n!.text.length).toBeGreaterThan(60);
  });

  it.each(SUPPORTED)('%s does NOT carry langNotice (keeps EN/TEST A payload unchanged)', (loc) => {
    expect(common(loc)).not.toHaveProperty('langNotice');
  });

  it('text is exactly the two agreed statements — auto-translated; team languages (no "write to us in your language", Ryan 12-08)', () => {
    for (const loc of NEEDS_NOTICE) {
      const n = common(loc).langNotice as Record<string, string>;
      expect(n.text.split(/[.。!?！？।۔]/).filter((s) => s.trim()).length).toBe(2);
    }
  });
});

describe('placement', () => {
  const layout = readFileSync(join(ROOT, 'app/[locale]/layout.tsx'), 'utf8');
  const contactPage = readFileSync(join(ROOT, 'components/pages/ContactPage.tsx'), 'utf8');

  it('layout mounts hide rule + pre-paint script + bar, in that order, only on non-native locales', () => {
    expect(layout).toMatch(
      /\{hasNativeSupport\(loc\) \? \(\s*<ScrollToTop \/>\s*\) : \(\s*<>\s*<ScrollToTop \/>\s*<style dangerouslySetInnerHTML=\{\{ __html: LANG_NOTICE_HIDE_CSS \}\} \/>\s*<script dangerouslySetInnerHTML=\{\{ __html: LANG_NOTICE_PREPAINT_SCRIPT \}\} \/>\s*<LanguageSupportNotice locale=\{loc\} variant="bar" \/>/,
    );
    // Never `cond && <…>`: its `false` is serialized into the RSC payload of
    // EVERY page (incl. the 14 TEST A pages) even when nothing renders.
    expect(layout).not.toMatch(/!hasNativeSupport\(loc\) &&/);
    expect(layout.match(/<ScrollToTop \/>/g)).toHaveLength(2);
    // Before the Navbar, so it sits at the very top of the page.
    expect(layout.indexOf('variant="bar"')).toBeLessThan(layout.indexOf('<Navbar '));
  });

  it('contact page shows the card variant', () => {
    expect(contactPage).toContain('<LanguageSupportNotice locale={locale} variant="card" />');
  });
});

const DAY = 24 * 60 * 60 * 1000;
const html = () => document.documentElement;

describe('bar behaviour in the browser (CAP-64 r2)', () => {
  beforeEach(() => {
    localStorage.clear();
    html().removeAttribute('data-ln-dismissed');
    document.body.innerHTML = '';
  });
  afterEach(() => {
    cleanup();
    vi.restoreAllMocks();
  });

  it('isLangNoticeDismissed: same 30-day rule as the pre-paint script', () => {
    const now = Date.now();
    expect(isLangNoticeDismissed(now)).toBe(false);
    localStorage.setItem(LANG_NOTICE_STORAGE_KEY, String(now - 29 * DAY));
    expect(isLangNoticeDismissed(now)).toBe(true);
    localStorage.setItem(LANG_NOTICE_STORAGE_KEY, String(now - 31 * DAY));
    expect(isLangNoticeDismissed(now)).toBe(false);
    localStorage.setItem(LANG_NOTICE_STORAGE_KEY, 'garbage');
    expect(isLangNoticeDismissed(now)).toBe(false);
  });

  it('isLangNoticeDismissed: storage that throws (private mode) means not dismissed', () => {
    vi.spyOn(Storage.prototype, 'getItem').mockImplementation(() => {
      throw new Error('denied');
    });
    expect(isLangNoticeDismissed()).toBe(false);
  });

  it('client-side locale switch: a mounted bar re-hides itself when dismissal is stored', () => {
    // What a ja → en → ja client navigation leaves behind: <html> attributes were
    // reset by React and the inline script never re-ran, but storage remembers.
    localStorage.setItem(LANG_NOTICE_STORAGE_KEY, String(Date.now() - DAY));
    render(<LanguageSupportNotice locale="ja" variant="bar" />);
    expect(html().hasAttribute('data-ln-dismissed')).toBe(true);
  });

  it('no stored dismissal: mounting leaves the bar showing', () => {
    render(<LanguageSupportNotice locale="ja" variant="bar" />);
    expect(html().hasAttribute('data-ln-dismissed')).toBe(false);
  });

  it('dismiss: stores the time, hides the bar, moves focus to #main-content without scrolling', () => {
    const main = document.createElement('main');
    main.id = 'main-content';
    document.body.appendChild(main);
    const focusSpy = vi.spyOn(main, 'focus');
    const { getByRole } = render(<LanguageSupportNotice locale="ja" variant="bar" />);

    fireEvent.click(getByRole('button', { name: 'langNotice.close' }));

    expect(isLangNoticeDismissed()).toBe(true);
    expect(html().hasAttribute('data-ln-dismissed')).toBe(true);
    expect(document.activeElement).toBe(main);
    expect(focusSpy).toHaveBeenCalledWith({ preventScroll: true });
    expect(main.getAttribute('tabindex')).toBe('-1');
    // The outline rule keys on this marker, so no focus ring is painted on <main>.
    expect(main.hasAttribute('data-ln-focus')).toBe(true);

    // The temporary tabindex is gone once focus moves on.
    main.blur();
    expect(main.hasAttribute('tabindex')).toBe(false);
    expect(main.hasAttribute('data-ln-focus')).toBe(false);
  });

  it('dismiss without a #main-content does not throw', () => {
    const { getByRole } = render(<LanguageSupportNotice locale="ko" variant="bar" />);
    expect(() => fireEvent.click(getByRole('button', { name: 'langNotice.close' }))).not.toThrow();
    expect(html().hasAttribute('data-ln-dismissed')).toBe(true);
  });

  it('the layout never renders a tabindex on <main> (EN / TEST A HTML unchanged)', () => {
    const layout = readFileSync(join(ROOT, 'app/[locale]/layout.tsx'), 'utf8');
    expect(layout).toContain('<main id="main-content">');
  });
});
