'use client';

import { useCallback, useLayoutEffect } from 'react';
import { useTranslations } from 'next-intl';
import { Languages, X } from 'lucide-react';
import { hasNativeSupport, type Locale } from '@/i18n/config';
import { CARD, GOLD_ON_DARK, NAVY, TEXT, TEXT_MID, neu } from '@/lib/theme';

/**
 * Tells a visitor on one of the 11 machine-translated locales that the page is
 * an automatic translation, there to help them learn about our projects, and
 * which languages the team actually speaks. Renders nothing for en / zh /
 * zh-Hant (hasNativeSupport) — so the EN pages, including the 14 TEST A pages,
 * never see an element, a string or a client reference from it.
 *
 * Two placements only (CAP-64, Ryan 2026-12-08):
 *   variant="bar"  — a thin dismissible navy strip above the Navbar, every page.
 *   variant="card" — the "Languages we speak" card on /contact, replacing the
 *                    old negative-toned grey notice.
 *
 * Copy lives in the shell namespace `common.langNotice`, hand-written per
 * locale, and ONLY in the 11 locales that show it: adding it to en/zh/zh-Hant
 * would put unused strings into every EN page's client payload (and change the
 * TEST A pages). message-parity only requires non-EN locales to carry EN's
 * keys, not the reverse.
 *
 * Bar dismissal: localStorage[LANG_NOTICE_STORAGE_KEY] = time of dismissal,
 * honoured for 30 days. The locale layout renders, immediately BEFORE the bar,
 * the hide rule (LANG_NOTICE_HIDE_CSS) and the pre-paint script
 * (LANG_NOTICE_PREPAINT_SCRIPT) that sets `data-ln-dismissed` on <html>. Both
 * precede the bar in the stream, so no chunk boundary can let the bar paint
 * before the rule applies: a returning visitor who closed it never sees it
 * flash, and nothing shifts.
 *
 * Client-side locale switches (CAP-64 r2): the language menu is next-intl's
 * <Link locale=…> → next/link, a client RSC navigation, not a document load.
 * <html> is rendered by app/[locale]/layout.tsx, so a locale change re-creates
 * that layout and React 19 resets the <html> singleton's attributes, dropping
 * `data-ln-dismissed`; the inline pre-paint script does not run again either
 * (scripts inserted by React never execute). So the bar re-reads the stored
 * dismissal itself in a layout effect, which runs in the same commit, before
 * the browser paints — no flash on ja → en → ja.
 *
 * After dismissal, focus moves to #main-content (CAP-64 r2) so keyboard and
 * screen-reader users are not left on a removed button. The tabindex is added
 * only for that moment (and removed on blur), never rendered, so EN pages and
 * the TEST A HTML are unchanged; its outline is suppressed by the same
 * locale-only style tag, and preventScroll keeps the viewport still.
 *
 * `locale` is a prop rather than useLocale() because tests/setup.ts
 * hard-mocks useLocale() to 'en'.
 */

export const LANG_NOTICE_STORAGE_KEY = 'rs_lang_notice_v1';
const DISMISS_MS = 30 * 24 * 60 * 60 * 1000;
export const LANG_NOTICE_BAR_ID = 'rs-lang-notice';

/** Inline, synchronous, runs before the bar is parsed. Kept tiny and try/catch'd (Safari private mode). */
export const LANG_NOTICE_PREPAINT_SCRIPT =
  `try{var t=+localStorage.getItem('${LANG_NOTICE_STORAGE_KEY}');` +
  `if(t&&Date.now()-t<${DISMISS_MS})document.documentElement.setAttribute('data-ln-dismissed','')}catch(e){}`;

export const LANG_NOTICE_HIDE_CSS =
  `html[data-ln-dismissed] #${LANG_NOTICE_BAR_ID}{display:none}` +
  `#main-content[data-ln-focus]:focus{outline:none}`;

const DISMISSED_ATTR = 'data-ln-dismissed';

/** Same rule as the pre-paint script, for client-side navigations. */
export function isLangNoticeDismissed(now: number = Date.now()): boolean {
  try {
    const t = Number(localStorage.getItem(LANG_NOTICE_STORAGE_KEY));
    return Boolean(t) && now - t < DISMISS_MS;
  } catch {
    return false;
  }
}

/** Moves focus to <main> without scrolling; the temporary tabindex goes away on blur. */
export function focusMainContent(): void {
  const main = document.getElementById('main-content');
  if (!main) return;
  if (!main.hasAttribute('tabindex')) {
    main.setAttribute('tabindex', '-1');
    main.setAttribute('data-ln-focus', '');
    main.addEventListener(
      'blur',
      () => {
        main.removeAttribute('tabindex');
        main.removeAttribute('data-ln-focus');
      },
      { once: true },
    );
  }
  main.focus({ preventScroll: true });
}

/** The team's languages, each in its own name — identical on every locale. */
const TEAM_LANGUAGES = [
  { label: 'English', lang: 'en' },
  { label: '普通话', lang: 'zh-Hans' },
  { label: '粵語', lang: 'yue-Hant' },
] as const;

interface LanguageSupportNoticeProps {
  locale: Locale;
  variant: 'bar' | 'card';
  className?: string;
}

export default function LanguageSupportNotice({ locale, variant, className = '' }: LanguageSupportNoticeProps) {
  if (hasNativeSupport(locale)) return null;
  return variant === 'bar' ? <NoticeBar /> : <NoticeCard className={className} />;
}

function NoticeBar() {
  const t = useTranslations('common');

  // Client-side locale switch: see the header comment. Runs before paint.
  useLayoutEffect(() => {
    if (isLangNoticeDismissed()) document.documentElement.setAttribute(DISMISSED_ATTR, '');
  }, []);

  const dismiss = useCallback(() => {
    try {
      localStorage.setItem(LANG_NOTICE_STORAGE_KEY, String(Date.now()));
    } catch {
      // Storage unavailable (private mode): still hide it for this page view.
    }
    document.documentElement.setAttribute(DISMISSED_ATTR, '');
    focusMainContent();
  }, []);

  return (
    <div
      id={LANG_NOTICE_BAR_ID}
      role="region"
      aria-label={t('langNotice.title')}
      style={{ backgroundColor: NAVY, borderBottom: `2px solid ${GOLD_ON_DARK}` }}
    >
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 flex items-center gap-3">
        <Languages size={16} aria-hidden="true" className="shrink-0" style={{ color: GOLD_ON_DARK }} />
        <p className="flex-1 min-w-0 text-xs leading-snug py-2" style={{ color: '#fff' }}>
          {t('langNotice.text')}
        </p>
        <button
          type="button"
          onClick={dismiss}
          aria-label={t('langNotice.close')}
          className="shrink-0 inline-flex items-center justify-center cursor-pointer hover:opacity-80"
          style={{ width: 44, height: 44, marginInlineEnd: -12, color: '#fff', background: 'transparent', border: 0 }}
        >
          <X size={18} aria-hidden="true" />
        </button>
      </div>
    </div>
  );
}

function NoticeCard({ className }: { className: string }) {
  const t = useTranslations('common');

  return (
    <section
      aria-labelledby="lang-notice-title"
      className={`rounded-xl p-5 mb-6 ${className}`}
      style={{
        boxShadow: neu(4),
        backgroundColor: CARD,
        // Logical property, not borderLeft — fa and ar render RTL.
        borderInlineStart: `4px solid ${NAVY}`,
      }}
    >
      <h3 id="lang-notice-title" className="flex items-center gap-2 text-lg font-bold mb-3" style={{ color: TEXT }}>
        <Languages size={20} aria-hidden="true" className="shrink-0" />
        {t('langNotice.title')}
      </h3>
      <p className="text-sm leading-relaxed" style={{ color: TEXT_MID }}>
        {t('langNotice.text')}
      </p>
      <ul className="flex flex-wrap gap-2 mt-3">
        {TEAM_LANGUAGES.map(({ label, lang }) => (
          <li
            key={lang}
            lang={lang}
            className="rounded-full px-3 py-1 text-sm font-semibold"
            style={{ backgroundColor: NAVY, color: '#fff' }}
          >
            {label}
          </li>
        ))}
      </ul>
    </section>
  );
}
