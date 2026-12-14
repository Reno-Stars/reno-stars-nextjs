import { NextIntlClientProvider } from 'next-intl';
import { getMessages, getTranslations, setRequestLocale } from 'next-intl/server';
import { notFound } from 'next/navigation';
import { headers } from 'next/headers';
import { locales, type Locale, isRtl, hasNativeSupport } from '@/i18n/config';
import { SHELL_NAMESPACES } from '@/i18n/clientNamespaces';
import { pickMessages } from '@/i18n/pickMessages';
import { LocalBusinessSchema, WebSiteSchema } from '@/components/structured-data';
import GoogleAnalytics from '@/components/GoogleAnalytics';
import MicrosoftClarity from '@/components/MicrosoftClarity';
import MetaPixel from '@/components/MetaPixel';
import WebMcpTools from '@/components/WebMcpTools';
import GoogleAdsConversion from '@/components/GoogleAdsConversion';
import Navbar from '@/components/Navbar';
import ScrollToTop from '@/components/ScrollToTop';
import Footer from '@/components/Footer';
import LanguageSupportNotice, { LANG_NOTICE_HIDE_CSS, LANG_NOTICE_PREPAINT_SCRIPT } from '@/components/LanguageSupportNotice';
// Nav-scoped reads (tag `nav:globals`, ≤24h TTL): the footer/nav shows globals on
// EVERY page, so reading the per-content tags (company/services/service-areas/
// social-links) here meant any global edit regenerated all ~13k pages. These
// variants decouple the shell so a global edit only refreshes the page that
// FEATURES it (services page, contact, areas index), not the whole site. ISR Phase 2.
import { getCompanyForNav, getSocialLinksForNav, getServicesForNav, getServiceAreasForNav } from '@/lib/db/queries';
import { getGoogleReviews } from '@/lib/google-reviews';
import { ASSET_ORIGIN } from '@/lib/storage';
import { NAVY } from '@/lib/theme';
import { minimalLocalized } from '@/lib/utils';
import { isTestAPath, TEST_A_FROZEN_FACTS, withTestAFrozenFacts, withTestAFrozenMessages } from '@/lib/seo/test-a';
import { CAREERS_OPEN } from '@/lib/careers';
import { PATHNAME_HEADER } from '@/lib/seo/pathname-header';
import { COMPANY_STATS } from '@/lib/company-config';
import type { FooterCompactLabels } from '@/components/FooterCompact';


// SSR for the entire site (2026-06-08). `force-dynamic` cascades to every route
// under /[locale], so pages render on-demand and NOTHING is written to the ISR
// Full-Route Cache (the ISR-Write-Units bill). Rationale: this is a low-traffic
// site, so per-request SSR (~12ms renders, with all DB reads still served from
// the cheap Data Cache) is cheaper than ISR — which was paying a write unit on
// every crawl-driven cache-miss/eviction for pages that were never hit enough to
// benefit from caching. SEO is unchanged: crawlers get identical fully-rendered
// HTML. Bonus: content edits surface instantly (no cache to revalidate). High
// traffic pages can be reverted to ISR later if the site grows.
export const dynamic = 'force-dynamic';

interface LocaleLayoutProps {
  children: React.ReactNode;
  params: Promise<{ locale: string }>;
}


export default async function LocaleLayout({
  children,
  params,
}: LocaleLayoutProps) {
  const { locale } = await params;

  if (!locales.includes(locale as Locale)) {
    notFound();
  }

  setRequestLocale(locale);

  const [messages, t, navCompany, socialLinks, services, areas, googleReviews, requestHeaders] = await Promise.all([
    getMessages(),
    getTranslations({ locale, namespace: 'metadata' }),
    getCompanyForNav(),
    getSocialLinksForNav(),
    getServicesForNav(),
    getServiceAreasForNav(),
    getGoogleReviews(),
    headers(),
  ]);
  // SEO TEST A (lib/seo/test-a.ts): the 14 test pages keep the company facts they
  // had when the test started — footer "700+" and JSON-LD foundingDate 2020 —
  // while every other page shows the 2026-12-08 values. Only the two changed
  // fields are swapped, in place, so the serialized props keep their key order.
  const testA = isTestAPath(requestHeaders.get(PATHNAME_HEADER));
  const company = testA ? withTestAFrozenFacts(navCompany) : navCompany;
  const localBusinessDescription = t('localBusinessDescription');
  // TEST A pages also keep the pre-2026-12-12 basement copy in the shell payload.
  const shellPicked = pickMessages(messages as Record<string, unknown>, SHELL_NAMESPACES);
  const shellMessages = testA ? withTestAFrozenMessages(shellPicked) : shellPicked;

  // Strip the rich, all-locale Service/ServiceArea objects down to the minimal
  // { slug, title|name } shape the CLIENT Navbar/Footer actually render. The
  // full rows carry multi-paragraph `content`/`long_description`/meta fields ×
  // up to 14 locales; because Navbar/Footer are `'use client'`, the WHOLE prop
  // is serialized into the RSC flight payload on every page — the ~2.45MB
  // global baseline that drove Fast Origin Transfer (pages are force-dynamic, so
  // each cache-miss re-ships it origin→edge). pickLocale renders identically off
  // the slimmed { en, <locale> } field. LocalBusinessSchema keeps the full
  // `areas` (it's a server component — only its JSON-LD output hits the flight).
  const loc = locale as Locale;
  const navServices = services
    .filter((s) => s.isProjectType !== false)
    .map((s) => ({ slug: s.slug, title: minimalLocalized(s.title, loc) }));
  const footerServices = services
    .filter((s) => s.showOnServicesPage !== false)
    .map((s) => ({ slug: s.slug, title: minimalLocalized(s.title, loc) }));
  const footerAreas = areas.map((a) => ({ slug: a.slug, name: minimalLocalized(a.name, loc) }));

  // Site-polish A-5: the compact footer, everywhere but the 14 TEST A pages
  // (they get no new prop, so the legacy footer keeps their HTML byte-identical).
  // Its labels are translated HERE, server-side, so the new `footerCompact`
  // namespace never joins the client payload that every page ships.
  const footerCompact = testA ? undefined : await buildFooterCompactLabels(locale, navCompany);

  // suppressHydrationWarning: locale from URL params may differ during initial hydration;
  // also handles browser extensions (Grammarly, etc.) modifying the DOM
  return (
    <html lang={locale} dir={isRtl(locale as Locale) ? 'rtl' : 'ltr'} suppressHydrationWarning>
      <head>
        {/* Chrome WebMCP origin trial (Chrome 149–156, token expires 2026-11-16;
            renewal notes in .env.production.local). Activates the NATIVE
            document.modelContext for this origin — required for AI agents and
            Lighthouse's Agentic Browsing WebMCP audits to see the tools that
            WebMcpTools registers; without it the audits stay "not applicable"
            (they instrument the native implementation, not the polyfill). */}
        {process.env.WEBMCP_ORIGIN_TRIAL_TOKEN && (
          <meta httpEquiv="origin-trial" content={process.env.WEBMCP_ORIGIN_TRIAL_TOKEN} />
        )}
        {/* Preconnect for faster asset loading (implies dns-prefetch) */}
        <link rel="preconnect" href={ASSET_ORIGIN} crossOrigin="anonymous" />
        {/* Google user-content CDN serves the reviewer avatar PNGs that the
            TestimonialsSection marquee (homepage) + ReviewsPage render from
            `review.authorPhotoUri`. Preconnecting saves ~150–300ms on the
            first avatar fetch since the TLS+DNS+TCP for googleusercontent.com
            happens in parallel with HTML parsing instead of after the
            <img> tags resolve. crossOrigin=anonymous because Google's CDN
            requires it and the avatar URLs do not carry credentials. */}
        <link rel="preconnect" href="https://lh3.googleusercontent.com" crossOrigin="anonymous" />
        {/* No image preload here: the layout wraps EVERY page, and a
            high-priority preload of the homepage hero on pages that never show
            it competed with each page's own LCP image. Each page's hero <img>
            is in the server HTML with fetchpriority="high" (HeroSection,
            OptimizedImage `priority`), and React hoists a matching preload into
            <head> from that element — so a page only ever preloads what it
            actually renders. */}
        {/* RSS feed discovery — localized title per locale for accurate browser bookmark labels */}
        <link rel="alternate" type="application/rss+xml" title={
          locale === 'zh' ? 'Reno Stars 博客 RSS'
          : locale === 'zh-Hant' ? 'Reno Stars 部落格 RSS'
          : locale === 'ja' ? 'Reno Stars ブログ RSS'
          : locale === 'ko' ? 'Reno Stars 블로그 RSS'
          : locale === 'es' ? 'Reno Stars Blog RSS'
          : 'Reno Stars Blog RSS'
        } href={`/${locale}/feed.xml`} />
        <GoogleAnalytics />
        <MicrosoftClarity />
        <MetaPixel />
      </head>
      <body className="antialiased" suppressHydrationWarning>
        <GoogleAdsConversion />
        {/* WebMCP: expose the quote-request action to AI browsing agents */}
        <WebMcpTools />
        {/* Strip SERVER-ONLY namespaces from the client payload. These are
            used only in generateMetadata / server components (never in a
            'use client' file), so shipping them into every page's RSC stream
            and hydrating them client-side is pure waste. Verified against a
            scan of all 'use client' useTranslations() call sites. */}
        {/* Only SHELL_NAMESPACES ship on every page. Everything else is
            scoped to the route that renders it, via <ClientMessages>. See
            i18n/clientNamespaces.ts. */}
        <NextIntlClientProvider messages={shellMessages}>

          <WebSiteSchema locale={locale} />
          <LocalBusinessSchema
            company={company}
            socialLinks={socialLinks}
            areas={areas}
            googleRating={googleReviews.rating}
            googleReviewCount={googleReviews.userRatingCount}
            description={localBusinessDescription}
            {...(testA ? { foundingYear: TEST_A_FROZEN_FACTS.companyFoundingYear } : {})}
          />
          <a
            href="#main-content"
            className="sr-only focus:not-sr-only focus:fixed focus:z-[100] focus:top-2 focus:left-2 focus:px-4 focus:py-2 focus:rounded-lg focus:font-semibold"
            style={{ backgroundColor: NAVY, color: '#fff' }}
          >
            {locale === 'zh' ? '跳到主要内容' : locale === 'zh-Hant' ? '跳到主要內容' : 'Skip to main content'}
          </a>
          {/* CAP-64: translated-page language bar, ONLY on the 11 locales without
              native support. On en/zh/zh-Hant this slot is exactly the old ScrollToTop
              child — NOT `cond && …`, whose `false` would still be
              serialized into every page's RSC payload and change the 14 TEST A
              pages. The hide rule and the inline script both come before the bar,
              so a visitor who dismissed it (30 days) never sees it flash. */}
          {hasNativeSupport(loc) ? (
            <ScrollToTop />
          ) : (
            <>
              <ScrollToTop />
              <style dangerouslySetInnerHTML={{ __html: LANG_NOTICE_HIDE_CSS }} />
              <script dangerouslySetInnerHTML={{ __html: LANG_NOTICE_PREPAINT_SCRIPT }} />
              <LanguageSupportNotice locale={loc} variant="bar" />
            </>
          )}
          <Navbar company={company} services={navServices} />
          <main id="main-content">
            {children}
          </main>
          {/* Careers closed (lib/careers.ts): hide the footer link everywhere but
              the TEST A pages, which get NO new prop so they stay byte-identical. */}
          <Footer
            company={company}
            socialLinks={socialLinks}
            services={footerServices}
            areas={footerAreas}
            googleRating={googleReviews.rating}
            {...(CAREERS_OPEN || testA ? {} : { hideCareersLink: true })}
            {...(footerCompact ? { compact: footerCompact } : {})}
          />
        </NextIntlClientProvider>
      </body>
    </html>
  );
}

/** Strings for <FooterCompact>. Figures come from the company record (the same
 *  COMPANY_STATS-backed values the rest of the site shows) and are passed as
 *  STRINGS so ICU never applies number grouping ("2,021") or locale digits. */
async function buildFooterCompactLabels(
  locale: string,
  company: { liabilityCoverage: string; projectsCompleted: string },
): Promise<FooterCompactLabels> {
  const [fc, cta] = await Promise.all([
    getTranslations({ locale, namespace: 'footerCompact' }),
    getTranslations({ locale, namespace: 'cta' }),
  ]);
  return {
    company: fc('company'),
    allServices: fc('allServices'),
    trustLine: fc('trustLine', {
      liability: company.liabilityCoverage,
      projects: company.projectsCompleted,
      year: String(COMPANY_STATS.companyFoundingYear),
    }),
    member: fc('member', { name: 'Vancouver Construction Network' }),
    freeQuote: cta('freeQuote'),
    languages: fc('languages'),
    social: fc('social'),
  };
}
