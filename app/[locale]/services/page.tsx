import { Metadata } from 'next';
import { stripPriceDeep, filterPriceFaqs } from '@/lib/seo/strip-price-copy';
import { getTranslations, setRequestLocale } from 'next-intl/server';
import { ogLocaleMap, hasNativeSupport, type Locale } from '@/i18n/config';
import ServicesPage from '@/components/pages/ServicesPage';
import AnswerBlockSection from '@/components/home/AnswerBlockSection';
import { BreadcrumbSchema, ServiceSchema, FAQSchema } from '@/components/structured-data';
import { getLocalizedService } from '@/lib/data/services';
import { getBaseUrl, buildAlternates, buildOgImageUrl, SITE_NAME, buildAlternateLocales, slimForClient } from '@/lib/utils';
import { getCompanyFromDb, getServicesFromDb, getServiceAreasFromDb } from '@/lib/db/queries';
import ClientMessages from '@/components/ClientMessages';

interface PageProps {
  params: Promise<{ locale: string }>;
}

export async function generateMetadata({ params }: PageProps): Promise<Metadata> {
  const { locale } = await params;
  const t = await getTranslations({ locale, namespace: 'metadata.services' });

  const baseUrl = getBaseUrl();
  const ogImage = buildOgImageUrl(t('title'), t('description'));

  return {
    title: t('title'),
    description: t('description'),
    alternates: buildAlternates('/services/', locale),
    openGraph: {
      title: t('title'),
      description: t('description'),
      url: `${baseUrl}/${locale}/services/`,
      siteName: SITE_NAME,
      locale: ogLocaleMap[locale as Locale],
      alternateLocale: buildAlternateLocales(locale as Locale),
      type: 'website',
      images: [{ url: ogImage, width: 1200, height: 630, alt: t('title') }],
    },
    twitter: {
      card: 'summary_large_image',
      title: t('title'),
      description: t('description'),
      images: [{ url: ogImage, alt: t('title') }],
    },
  };
}

export default async function Page({ params }: PageProps) {
  const { locale } = await params;
  setRequestLocale(locale);

  const [company, rawServices, areas] = await Promise.all([
    getCompanyFromDb(),
    getServicesFromDb(),
    getServiceAreasFromDb(),
  ]);
  // DI-15: service-card copy is DB text quoting price tiers; filtered here.
  const services = rawServices.map((sv) => stripPriceDeep(sv));

  const [t, sectionT, aboutT] = await Promise.all([
    getTranslations({ locale, namespace: 'nav' }),
    getTranslations({ locale, namespace: 'section' }),
    getTranslations({ locale, namespace: 'aboutPage' }),
  ]);

  // Hub-level FAQs reuse the aboutPage.faq translations (q1–q5) which
  // cover: how long in business, licensing/insurance, service areas, getting
  // started, and what makes Reno Stars different. These are general questions
  // equally relevant on the services hub as on the about page — no separate
  // translation keys needed. Mirrors about/page.tsx exactly.
  //
  // next-intl returns the namespaced key string (e.g. "aboutPage.faq.q1")
  // for missing translations rather than throwing. Filter those out so
  // locales with partial aboutPage translations degrade gracefully.
  // faq.a* answers carry a {years} ICU placeholder ("over {years} years of
  // combined experience"). Provide it or next-intl raises a FORMATTING_ERROR
  // (fatal in dev per i18n/request.ts; prod would leave the literal token).
  const faqVars = { years: company.yearsExperience };
  const hubFaqs = [1, 2, 3, 4, 5]
    .map((i) => ({
      question: aboutT(`faq.q${i}`, faqVars),
      answer: aboutT(`faq.a${i}`, faqVars),
    }))
    .filter(
      ({ question, answer }) =>
        !question.startsWith('aboutPage.') && question.length > 0 && answer.length > 0
    );
  const breadcrumbs = [
    { name: t('home'), url: `/${locale}/` },
    { name: t('services'), url: `/${locale}/services/` },
  ];

  const visibleServices = services.filter((s) => s.showOnServicesPage !== false);

  // AnswerBlockSection adds an explicit Q+A surface ("What does Reno Stars do?"
  // + citable services list) at the top of the page — same pattern PR #63
  // landed on /. Per the 2026-05-27 on-page scanner finding onpg-99ead134676b,
  // the services index page was missed in that rollout. Same translation keys
  // as homepage (messages/<locale>/section.json). Only renders when all four
  // keys resolve for the locale — keys exist for `en` + `zh` today; other
  // locales fall through gracefully (no broken-string SSR until proper
  // translations are backfilled).
  //
  // 2026-05-27T19:30Z fix-forward from PR #69 §7 monitoring: next-intl's
  // `getTranslations()` does NOT throw on MISSING_MESSAGE — it logs a
  // warning and returns the namespaced key as a string (e.g.
  // `"section.whatDoesRenoStarsDo"`). My earlier try/catch caught nothing.
  // Detection is now string-equality against the namespaced key. Verified
  // live regression on /ja/services/ + /ko/services/ post-PR #69 deploy
  // before this fix landed.
  function answerBlockTranslations(): {
    question: string;
    answer: string;
    servicesTitle: string;
    viewServiceLabel: string;
  } | null {
    const lookup = (key: string): string | null => {
      const value = sectionT(key);
      // Missing translation falls back to namespaced key in next-intl's
      // default config. Treat that as absent so we don't render literal
      // "section.whatDoesRenoStarsDo" as an h2 in production HTML.
      if (value === `section.${key}`) return null;
      return value;
    };
    // renoStarsAnswerTemplate / viewServiceLink carry {year}/{service} ICU
    // placeholders that AnswerBlockSection substitutes via .replace(). Feed each
    // placeholder back as its own value so next-intl formats without a
    // FORMATTING_ERROR (fatal in dev per i18n/request.ts) while leaving the
    // literal token intact for the component to replace.
    const templated = (raw: string, key: string) => (raw === `section.${key}` ? null : raw);
    const question = lookup('whatDoesRenoStarsDo');
    const answer = templated(sectionT('renoStarsAnswerTemplate', { year: '{year}' }), 'renoStarsAnswerTemplate');
    const servicesTitle = lookup('servicesWeCover');
    const viewServiceLabel = templated(sectionT('viewServiceLink', { service: '{service}' }), 'viewServiceLink');
    if (!question || !answer || !servicesTitle || !viewServiceLabel) return null;
    return { question, answer, servicesTitle, viewServiceLabel };
  }

  // <ServicesPage> is a `'use client'` component, so every prop is serialized
  // into the RSC flight payload — the same trap the layout documents on
  // `minimalLocalized`. Measured on /en/services/ before this: 2.27 MB of props,
  // of which 1.26 MB was `ServiceArea.content` and 0.72 MB was
  // `Service.long_description` — two fields the services HUB never renders (it
  // shows service title/description/tags/icon and area name/description; the
  // long copy belongs to /services/[slug] and /areas/[city]).
  //
  // So: drop those, and collapse what remains to `{ en, <locale> }`.
  // `getLocalizedService`/`getLocalizedArea` read every dropped field through
  // `pickLocaleOptional`, which returns `undefined` for a missing key — the same
  // value the component already ignored. `areas` (unslimmed) still feeds
  // ServiceSchema above, which is a server component.
  const loc = locale as Locale;
  const clientServices = visibleServices.map((s) =>
    slimForClient(s, loc, ['long_description', 'benefits']),
  );
  const clientAreas = areas.map((a) =>
    slimForClient(a, loc, ['content', 'highlights', 'metaTitle', 'metaDescription']),
  );

  const answerBlockT = answerBlockTranslations();
  const answerBlockServices = visibleServices.map((s) => {
    const localized = getLocalizedService(s, locale as Locale);
    return { slug: s.slug, title: localized.title };
  });

  return (
    <ClientMessages ns={['areas', 'cta', 'homeLinks', 'nearMe', 'pageLinks', 'projects']}>
      <BreadcrumbSchema items={breadcrumbs} locale={locale} />
      {/* Hub-level Service schema — represents the overall renovation services
          category at the services hub URL. Individual service detail pages
          (app/[locale]/services/[slug]/page.tsx) have their own Service schemas.
          Source: on-page scanner finding on-page-f9c3e1b8d2a5 (2026-08-04). */}
      <ServiceSchema
        company={company}
        serviceName="Home Renovation Services"
        {...(hasNativeSupport(locale as Locale)
          ? {
              serviceDescription:
                "Kitchen, bathroom, whole house, basement, and commercial renovations across Metro Vancouver. Licensed, insured, 20+ years experience.",
            }
          : {})}
        areaServed={areas.map((a) => a.name.en)}
        url={`/${locale}/services/`}
      />
      {/* Hub-level FAQPage schema — covers cross-service questions: licensing,
          insurance, service areas, getting started, and differentiators.
          Individual service detail pages have their own service-specific
          FAQPage schemas. This schema surfaces in Google's rich snippets for
          "{service} contractor Vancouver" queries that land on the hub.
          Source: on-page scanner finding on-page-9e16c591391d (2026-06-18). */}
      <FAQSchema faqs={filterPriceFaqs(hubFaqs)} locale={locale} />
      {answerBlockT && (
        <AnswerBlockSection
          foundingYear={company.foundingYear}
          services={answerBlockServices}
          translations={answerBlockT}
        />
      )}
      <ServicesPage locale={locale as Locale} company={company} services={clientServices} areas={clientAreas} />
    </ClientMessages>
  );
}
