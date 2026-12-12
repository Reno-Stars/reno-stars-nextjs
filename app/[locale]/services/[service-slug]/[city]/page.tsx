import { Metadata } from 'next';
import { getTranslations, setRequestLocale } from 'next-intl/server';
import { notFound } from 'next/navigation';
import { ogLocaleMap, hasNativeSupport, type Locale, INDEXABLE_SERVICE_CITY_LOCALES, isIndexableServiceCityLocale } from '@/i18n/config';
import { getLocalizedService } from '@/lib/data/services';
import { getLocalizedProject } from '@/lib/data/projects';
import { getLocalizedArea } from '@/lib/data/areas';
import type { ServiceType } from '@/lib/types';
import { getCompanyFromDb, getServicesFromDb, getServiceAreasFromDb, getProjectsByAreaFromDb, getProjectsFromDb, getFaqsByAreaFromDb } from '@/lib/db/queries';
import ServiceLocationPage from '@/components/pages/ServiceLocationPage';
import { BreadcrumbSchema, ServiceSchema, FAQSchema } from '@/components/structured-data';
import { getBaseUrl, buildAlternates, SITE_NAME, pickLocale, buildAlternateLocales} from '@/lib/utils';
import { images as siteImages } from '@/lib/data';
import { pickServiceAreaFaqs, pickServiceCityProjects, summarizeProjectCosts } from '@/lib/seo/combo-content';

interface PageProps {
  params: Promise<{ locale: string; 'service-slug': string; city: string }>;
}

// FULLY DYNAMIC — see /services/{svc}/page.tsx for full root-cause
// notes. Same Next 16 prerender-shell regression; same workaround.
import { serviceCityOverrides } from '@/lib/data/seo-overrides';
import { isTestA, withTestAFrozenFacts } from '@/lib/seo/test-a';
import { getComboTitleOverride, getComboH1Override } from '@/lib/seo/vancouver-consolidation';
import { stripPriceDeep, stripPriceTitle, stripPriceProse, filterPriceFaqs, firstPriceFree } from '@/lib/seo/strip-price-copy';
import ClientMessages from '@/components/ClientMessages';

export const dynamic = 'force-dynamic';

type ComboMetaT = Awaited<ReturnType<typeof getTranslations<'metadata.serviceLocation'>>>;

/**
 * The SERP/OG title + description for a service×city combo, including the
 * rank-tracker keyword overrides. Shared by generateMetadata and the share card
 * below so the two cannot drift apart.
 */
function buildComboMeta(args: {
  locale: string;
  serviceSlug: string;
  city: string;
  serviceTitle: string;
  areaName: string;
  tags?: string[];
  years: string;
  t: ComboMetaT;
}): { title: string; description: string } {
  const { locale, serviceSlug, city, serviceTitle, areaName, tags, years, t } = args;
  const tagline = tags?.slice(0, 2).join(' & ') ?? '';
  const tParams = { service: serviceTitle, area: areaName, years, tagline };
  // Use tagline variant only if it fits within ~60 chars (Google truncation limit)
  const titleWithTagline = tagline ? t('titleWithTagline', tParams) : '';
  let title = titleWithTagline && titleWithTagline.length <= 60
    ? titleWithTagline
    : t('title', tParams);
  let description = t('description', tParams);

  // High-priority keyword overrides driven by the local rank tracker (2026-04-08).
  // For specific city+service combos that are underperforming OR that hold the
  // most search volume, hand-tune the title/meta to put the exact keyword in
  // the title and boost CTR. EN only — Chinese keywords are different.
  const overrideKey = `${serviceSlug}/${city}`;
  const { en: enOverrides, zh: zhOverrides } = serviceCityOverrides(years);
  if (locale === 'en' && enOverrides[overrideKey]) {
    title = enOverrides[overrideKey].title;
    description = enOverrides[overrideKey].description;
  }
  // ZH overrides — parallel of the EN cabinet city CTR fix (commit 55f6962).
  // Mandarin Vancouver homeowners search 厨柜翻新 / 厨柜喷漆 / 厨柜重新喷漆
  // for cabinet refinishing work — terms not surfaced by the generic combo
  // template. Mirrors the EN "Cabinet Resurfacing & Refinishing {City}" pattern.
  if (locale === 'zh' && zhOverrides[overrideKey]) {
    title = zhOverrides[overrideKey].title;
    description = zhOverrides[overrideKey].description;
  }
  // Vancouver consolidation (2026-12-08): exact per-page title, all three
  // Chinese/English locales incl. zh-Hant. Never a TEST A page.
  const pageTitle = getComboTitleOverride(locale, serviceSlug, city);
  if (pageTitle) title = pageTitle;

  // DI-15: no prices in the SERP/OG title or description of a non-test-A
  // combo. TEST A (lib/seo/test-a.ts) keeps its original copy byte-for-byte;
  // seo-overrides.ts itself is not edited.
  // Each candidate is stripped on its own (override → template), first
  // non-empty wins.
  if (!isTestA(locale, serviceSlug, city)) {
    // The last fallback is non-empty and price-free (never '').
    title = firstPriceFree(stripPriceTitle, [title, t('title', tParams)], 'Reno Stars');
    description = firstPriceFree(stripPriceProse, [description, t('description', tParams)], title);
  }

  return { title, description };
}

export async function generateMetadata({ params }: PageProps): Promise<Metadata> {
  const { locale, 'service-slug': serviceSlug, city } = await params;
  const [services, areas] = await Promise.all([getServicesFromDb(), getServiceAreasFromDb()]);
  const service = services.find((s) => s.slug === serviceSlug);
  const area = areas.find((a) => a.slug === city);

  if (!service || !area || service.showOnServicesPage === false) {
    return { title: 'Page Not Found', robots: { index: false, follow: false } };
  }

  const localizedService = getLocalizedService(service, locale as Locale);
  const localizedArea = getLocalizedArea(area, locale as Locale);
  const baseUrl = getBaseUrl();

  const [t, company] = await Promise.all([
    getTranslations({ locale, namespace: 'metadata.serviceLocation' }),
    getCompanyFromDb(),
  ]);
  const { title, description } = buildComboMeta({
    locale,
    serviceSlug,
    city,
    serviceTitle: localizedService.title,
    areaName: localizedArea.name,
    tags: localizedService.tags,
    years: company.yearsExperience,
    t,
  });
  const ogImage = service.image || siteImages.hero;

  // This route is gated by `indexableServiceCity`, NOT by `indexableLeaf`.
  // The two were the same flag until 2026-08-26, and that is how the noindex
  // here silently came off 1,694 URLs the sitemap has never submitted — see
  // the long note on LocaleMeta.indexableServiceCity in i18n/config.ts.
  //
  // Open for en/zh/zh-Hant, closed for the other eleven, on GSC-measured
  // clicks for this route. The SAME list drives the hreflang set below and the
  // sitemap's SERVICE_CITY_LOCALES, so robots, hreflang and the sitemap cannot
  // disagree about a URL again.
  const isIndexableLocale = isIndexableServiceCityLocale(locale);

  return {
    title,
    description,
    ...(isIndexableLocale ? {} : { robots: { index: false, follow: true } }),
    alternates: buildAlternates(`/services/${serviceSlug}/${city}/`, locale, INDEXABLE_SERVICE_CITY_LOCALES),
    openGraph: {
      title,
      description,
      url: `${baseUrl}/${locale}/services/${serviceSlug}/${city}/`,
      siteName: SITE_NAME,
      locale: ogLocaleMap[locale as Locale],
      alternateLocale: buildAlternateLocales(locale as Locale),
      type: 'website',
      images: [{ url: ogImage, width: 1200, height: 630, alt: title }],
    },
    twitter: {
      card: 'summary_large_image',
      title,
      description,
      images: [{ url: ogImage, alt: title }],
    },
  };
}

export default async function Page({ params }: PageProps) {
  const { locale, 'service-slug': serviceSlug, city } = await params;
  setRequestLocale(locale);

  const [latestCompany, services, areas] = await Promise.all([
    getCompanyFromDb(),
    getServicesFromDb(),
    getServiceAreasFromDb(),
  ]);
  // TEST A pages keep the company facts they started with (lib/seo/test-a.ts);
  // `company` is serialized into this page's client props, so swap them here too.
  const company = isTestA(locale, serviceSlug, city) ? withTestAFrozenFacts(latestCompany) : latestCompany;
  const rawService = services.find((s) => s.slug === serviceSlug);
  const rawArea = areas.find((a) => a.slug === city);

  if (!rawService || !rawArea || rawService.showOnServicesPage === false) {
    notFound();
  }

  // DI-15 price removal, at the route boundary. Every price on this page comes
  // from the DB rows read here (service / area copy, FAQ answers, project
  // budget_range → the cost stat and project cards) or from the service FAQ
  // messages below, so stripping these inputs removes them all — the database
  // and ServiceLocationPage itself are untouched. TEST A pages take the
  // original objects (same references), so their output is byte-identical.
  const stripPrices = !isTestA(locale, serviceSlug, city);
  const service = stripPrices ? stripPriceDeep(rawService) : rawService;
  const area = stripPrices ? stripPriceDeep(rawArea) : rawArea;

  const [rawAreaProjects, rawProjectPool, areaFaqs, t, faqT] = await Promise.all([
    getProjectsByAreaFromDb(area.name.en),
    // Full published-project pool powers the honest related-project fallback
    // (same-service other-city / same-city other-service) when this exact
    // city×service has no completed project of its own. See lib/seo/combo-content.
    getProjectsFromDb(),
    getFaqsByAreaFromDb(area.id),
    getTranslations({ locale, namespace: 'nav' }),
    getTranslations({ locale, namespace: 'faq' }),
  ]);
  const areaProjects = stripPrices ? rawAreaProjects.map((p) => stripPriceDeep(p)) : rawAreaProjects;
  const projectPool = stripPrices ? rawProjectPool.map((p) => stripPriceDeep(p)) : rawProjectPool;

  // Derive the related-project selection and the general cost figure HERE, on
  // the server. These used to be computed inside ServiceLocationPage from a
  // `projectPool` prop carrying EVERY published project — so all of those rows,
  // in all 14 locales, were serialised into this page's flight payload just to
  // produce a few cards and one number. That was the bulk of the 4.46 MB this
  // route shipped (measured 2026-09-02). Same functions, same inputs, same
  // output; only where they run changed.
  const localizedPool = (projectPool.length ? projectPool : areaProjects)
    .map((p) => getLocalizedProject(p, locale as Locale));
  // Fallback is same-city + residential only; the 14 Test A pages keep the old
  // selection until Test A ends (2027-02-04) — see pickServiceCityProjects.
  const combo = pickServiceCityProjects(localizedPool, area.name.en, city, serviceSlug);
  const generalCostSummary = summarizeProjectCosts(
    localizedPool.filter((p) => p.service_type === serviceSlug),
    2,
  );

  const localizedService = getLocalizedService(service, locale as Locale);
  const localizedArea = getLocalizedArea(area, locale as Locale);
  const loc = locale as Locale;

  // Area-specific FAQs from database, SERVICE-SCOPED then localized. The combo
  // used to render the ENTIRE area FAQ set (14–17 Q&As) identically on every
  // service×city page and on the /areas/{city} hub — ~77% of the page's visible
  // text, so kitchen/{city}, bathroom/{city}, cabinet/{city} were near-clones of
  // each other and of the hub. pickServiceAreaFaqs keeps only the Q&As about
  // THIS service plus the city's generic Q&As, dropping other-service ones (a
  // bathroom page no longer carries kitchen/basement Q&As). See lib/seo/combo-content.
  const scopedAreaFaqs = pickServiceAreaFaqs(areaFaqs, serviceSlug);
  const dbFaqs = scopedAreaFaqs.map((faq) => ({
    id: faq.id,
    question: pickLocale(faq.question, loc),
    answer: pickLocale(faq.answer, loc),
  }));

  // Service-type FAQs from i18n (with {area} placeholder replaced by actual city name).
  // Wrap in safeFaq so a missing key degrades to empty rather than throwing
  // MISSING_MESSAGE — see /services/{svc}/page.tsx for why.
  const faqParams = { area: localizedArea.name };
  const safeFaq = (key: string): string => {
    try { return faqT(key, faqParams); }
    catch { return ''; }
  };
  const serviceFaqs = [
    { id: `${serviceSlug}-1`, question: safeFaq(`${serviceSlug}.q1`), answer: safeFaq(`${serviceSlug}.a1`) },
    { id: `${serviceSlug}-2`, question: safeFaq(`${serviceSlug}.q2`), answer: safeFaq(`${serviceSlug}.a2`) },
    { id: `${serviceSlug}-3`, question: safeFaq(`${serviceSlug}.q3`), answer: safeFaq(`${serviceSlug}.a3`) },
  ].filter((f) => f.question && f.answer);

  // Combine: area-specific first, then service-level. DI-15: priced answers are
  // removed (a cost question whose answer quoted amounts is dropped whole) —
  // never on TEST A, whose en FAQ messages are left exactly as they are.
  const allFaqs = [...dbFaqs, ...serviceFaqs];
  const faqs = stripPrices ? filterPriceFaqs(allFaqs) : allFaqs;

  const breadcrumbs = [
    { name: t('home'), url: `/${locale}/` },
    { name: t('services'), url: `/${locale}/services/` },
    { name: localizedService.title, url: `/${locale}/services/${serviceSlug}/` },
    { name: localizedArea.name, url: `/${locale}/services/${serviceSlug}/${city}/` },
  ];

  const tAreas = await getTranslations({ locale, namespace: 'areas' });
  const serviceTitle = tAreas('serviceInArea', { service: localizedService.title, area: localizedArea.name });
  const comboH1 = getComboH1Override(locale, serviceSlug, city);

  // Share URL is DERIVED from the canonical (same path string generateMetadata
  // passes to buildAlternates above) rather than rebuilt, so the two cannot
  // drift apart when a routing rule changes.
  const shareUrl = buildAlternates(`/services/${serviceSlug}/${city}/`, locale).canonical;
  // Share card mirrors the OG card — same title builder, same image.
  const tMeta = await getTranslations({ locale, namespace: 'metadata.serviceLocation' });
  const { title: shareTitle } = buildComboMeta({
    locale,
    serviceSlug,
    city,
    serviceTitle: localizedService.title,
    areaName: localizedArea.name,
    tags: localizedService.tags,
    years: company.yearsExperience,
    t: tMeta,
  });
  const ogImage = service.image || siteImages.hero;

  return (
    <ClientMessages ns={['areas', 'cta', 'lightbox', 'locationBenefits', 'modal', 'projects', 'share', 'wholeHouse']} keepPrices={!stripPrices} frozenTestA={!stripPrices}>
      <BreadcrumbSchema items={breadcrumbs} locale={locale} />
      {/* One Service node, provided by the layout Organization (by @id) and
          scoped to this city. The former LocalBusinessAreaSchema here declared
          a second business "Reno Stars - <City>" at the Richmond office
          address — removed 2026-09-24; there is one real location. */}
      <ServiceSchema
        company={company}
        serviceName={serviceTitle}
        {...(hasNativeSupport(locale as Locale)
          ? {
              serviceDescription:
                (service.long_description as { [k: string]: string | undefined } | undefined)?.[locale]
                  ?? localizedService.description,
              location: localizedArea.name,
            }
          : {})}
        areaServed={[localizedArea.name]}
        url={`/${locale}/services/${serviceSlug}/${city}/`}
        serviceRadiusKm={50}
      />
      <FAQSchema faqs={faqs} locale={locale} />
      <ServiceLocationPage
        locale={locale as Locale}
        serviceSlug={serviceSlug as ServiceType}
        citySlug={city}
        // Only present on override pages: an `h1Override: undefined` key would
        // still serialise ("$undefined") into every other page's flight payload.
        {...(comboH1 ? { h1Override: comboH1 } : {})}
        company={company}
        service={service}
        area={area}
        // Narrow to link chips — ServiceLocationPage is a client component, so
        // whole rows land in this page's flight payload (4.46 MB before this).
        services={services.map((sv) => ({ slug: sv.slug, title: sv.title }))}
        areas={areas.map((a) => ({ id: a.id, slug: a.slug, name: a.name }))}
        faqs={faqs}
        areaProjects={areaProjects}
        relatedProjects={combo.projects}
        relation={combo.relation}
        generalCostSummary={generalCostSummary}
        share={{ url: shareUrl, title: shareTitle, imageUrl: ogImage }}
      />
    </ClientMessages>
  );
}
