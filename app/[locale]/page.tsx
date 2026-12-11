import { Metadata } from "next";
import { stripPriceDeep, stripPriceTitle, stripPriceProse, filterPriceFaqs, firstPriceFree } from '@/lib/seo/strip-price-copy';

import { getTranslations, setRequestLocale } from "next-intl/server";
import { ogLocaleMap, type Locale } from "@/i18n/config";
import HomePage from "@/components/pages/HomePage";
import { BreadcrumbSchema, FAQSchema } from "@/components/structured-data";
import { getBaseUrl, buildAlternates, buildOgImageUrl, SITE_NAME, pickLocale, buildAlternateLocales} from '@/lib/utils';
import ClientMessages from '@/components/ClientMessages';
import { WORKSAFE_BC_LOGO } from "@/lib/data";
import {
  getCompanyFromDb,
  getServicesFromDb,
  getProjectsListFromDb,
  getTrustBadgesFromDb,
  getFaqsFromDb,
  getBlogPostsFromDb,
  getServiceAreasFromDb,
  getPartnersFromDb,
} from "@/lib/db/queries";
import { getGoogleReviews, serpRatingParams } from "@/lib/google-reviews";


interface PageProps {
  params: Promise<{ locale: string }>;
}


/**
 * The homepage's strongest SERP differentiator is the Google rating we already
 * emit as AggregateRating schema — a real, third-party-verifiable proof asset
 * (competitors lead with "Award-Winning"; we have no awards and must not imply
 * any). Leading the title with it is only honest if the number is the LIVE one,
 * so it is read from getGoogleReviews() — the same source the schema uses — and
 * never hardcoded in the message catalogue.
 *
 * serpRatingParams() returns null when the live payload is missing or not
 * credible, in which case we fall back to the `title`/`description` keys, which
 * make no rating claim at all. See lib/google-reviews.ts for why that matters.
 */
export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { locale } = await params;
  const [t, company, googleReviews] = await Promise.all([
    getTranslations({ locale, namespace: "metadata.home" }),
    getCompanyFromDb(),
    getGoogleReviews(),
  ]);
  const years = { years: company.yearsExperience };

  const rated = serpRatingParams(googleReviews);
  // DI-15: no prices on the home page — metadata included (some locales' copy quoted ranges).
  // Each candidate stripped on its own; the first non-empty one wins.
  // Last fallback is a non-empty, price-free string (never '').
  const title = firstPriceFree(stripPriceTitle,
    [rated ? t("titleRated", rated) : undefined, t("title", years)], "Reno Stars");
  const description = firstPriceFree(stripPriceProse,
    [rated ? t("descriptionRated", rated) : undefined, t("description", years)], title);

  const baseUrl = getBaseUrl();
  const ogImage = buildOgImageUrl(title, description);

  return {
    title,
    description,
    alternates: buildAlternates("/", locale),
    openGraph: {
      title,
      description,
      url: `${baseUrl}/${locale}/`,
      siteName: SITE_NAME,
      locale: ogLocaleMap[locale as Locale],
      alternateLocale: buildAlternateLocales(locale as Locale),
      type: "website",
      images: [
        { url: ogImage, width: 1200, height: 630, alt: title },
      ],
    },
    twitter: {
      card: "summary_large_image",
      title,
      description,
      images: [{ url: ogImage, alt: title }],
    },
  };
}

export default async function Page({ params }: PageProps) {
  const { locale: localeParam } = await params;
  const locale = localeParam as Locale;
  setRequestLocale(locale);

  // Fetch all data in parallel
  const [
    t,
    company,
    services,
    googleReviews,
    allProjects,
    trustBadges,
    faqs,
    blogPosts,
    areas,
    partners,
  ] = await Promise.all([
    getTranslations({ locale }),
    getCompanyFromDb(),
    getServicesFromDb(),
    getGoogleReviews(),
    getProjectsListFromDb(),
    getTrustBadgesFromDb(),
    getFaqsFromDb(),
    getBlogPostsFromDb(),
    getServiceAreasFromDb(),
    getPartnersFromDb(),
  ]);

  // Pre-compute localized data server-side
  const localizedAreas = areas.map((a) => ({
    slug: a.slug,
    name: a.name[locale],
  }));

  // Homepage gallery: only featured projects with hero images, up to 12
  const galleryProjects = allProjects
    .filter((p) => p.featured && p.hero_image)
    .slice(0, 12)
    .map((p) => ({
      image: p.hero_image,
      title: pickLocale(p.title, locale),
      category: pickLocale(p.category, locale),
      href: `/projects/${p.slug}`,
    }));
  const localizedBadges = trustBadges.map((b) => pickLocale(b, locale));
  // DI-15: FAQ answers and blog-card titles shown on the home page carry no
  // prices (the blog posts themselves keep theirs).
  const localizedFaqs = filterPriceFaqs(faqs.map((f) => ({
    id: f.id,
    question: pickLocale(f.question, locale),
    answer: pickLocale(f.answer, locale),
  })));
  const localizedBlogPosts = blogPosts
    .slice(0, 5)
    .map((p) => ({ slug: p.slug, title: stripPriceTitle(pickLocale(p.title, locale)) }));
  const localizedShowroom = {
    address: company.address,
    phone: company.phone,
  };
  const localizedPartners = partners.map((p) => ({
    name: pickLocale(p.name, locale),
    logo: p.logo,
    url: p.url,
    isHiddenVisually: p.isHiddenVisually,
  }));
  // Pass city names as a list (not comma-joined string) for structured
  // rendering in ContactSection — better chunkability for AI/LLM crawlers.
  // `name` is a per-locale lookup (`a.name[locale]`), so it is `string |
  // undefined` for any area missing a translation in this locale. Drop those
  // BEFORE slicing — filtering after would silently show fewer than 8 areas
  // whenever an untranslated one landed in the first 8.
  const areasList = localizedAreas
    .map((a) => a.name)
    .filter((name): name is string => Boolean(name))
    .slice(0, 8);

  const aboutItems = [
    {
      title: t("about.ourJourney"),
      text: t("aboutPage.journey.body"),
      // Structured sub-list: AI/LLM crawlers parse these as discrete facts.
      bulletItems: [
        "Quotes that grow with hidden items.",
        "Poor communication and delayed responses.",
        "Uncertain timelines and projects dragging on.",
        "Inconsistent workmanship due to unstable crews.",
      ],
    },
    {
      title: t("about.whatWeOffer"),
      text: t("aboutPage.offer.body"),
      bulletItems: [
        "Kitchen Renovation",
        "Bathroom Renovation",
        "Whole House Renovation",
        "Commercial Renovation",
      ],
    },
    {
      title: t("about.ourValues"),
      text: t("aboutPage.values.body"),
      bulletItems: null,
    },
    {
      title: t("about.whyChooseUs"),
      text: t("aboutPage.whyUs.body"),
      bulletItems: null,
    },
    {
      title: t("about.letsBuildTogether"),
      text: t("aboutPage.cta.body"),
      bulletItems: null,
    },
  ];

  const stats = [
    { value: `${company.yearsExperience}+`, label: t("stats.yearsExperience") },
    { value: company.projectsCompleted, label: t("stats.projectsCompleted") },
    { value: company.liabilityCoverage, label: t("stats.liabilityCoverage") },
    { value: '', label: t("stats.wcbCoverage"), image: WORKSAFE_BC_LOGO },
  ];

  // All translations computed server-side
  const translations = {
    hero: {
      transformYourSpace: t("hero.transformYourSpace"),
      professionalExcellenceDesc: t("hero.professionalExcellenceDesc", {
        experience: company.yearsExperience,
        coverage: company.liabilityCoverage,
      }),
      getFreeQuote: t("cta.getFreeQuote"),
      callNow: t("cta.callNow"),
      yearsExperience: t("stats.yearsExperience"),
      liabilityCoverage: t("stats.liabilityCoverage"),
      wcbCoverage: t("stats.wcbCoverage"),
      rating: t("stats.rating"),
      realEstateTitle: t("hero.realEstateTitle"),
      realEstateDesc: t("hero.realEstateDesc"),
      imageAlt: t("pageLinks.home.heroImageAlt"),
      slidesLabel: t("pageLinks.home.heroSlides"),
    },
    testimonials: {
      title: t("section.whatOurClientsSay"),
      subtitle: t("section.testimonialsSubtitle"),
      // Template: TestimonialsSection substitutes the live rating and count.
      allReviewsLink: t("homeLinks.allGoogleReviews", { rating: "{rating}", count: "{count}" }),
    },
    gallery: {
      title: t("section.ourPortfolio"),
      subtitle: t("section.gallerySubtitle2"),
      projectsLink: t("nav.projects"),
      beforeAfterLink: t("homeLinks.beforeAfterGallery"),
      designLink: t("homeLinks.designInspiration"),
    },
    services: {
      title: t("section.ourServices"),
      subtitle: t("section.servicesSubtitle"),
      processLink: t("homeLinks.processStepByStep"),
    },
    stats: { srTitle: t("stats.srStats") },
    about: {
      title: t("section.aboutUs"),
      subtitle: t("section.aboutSubtitle"),
      learnMoreLink: t("cta.aboutTagline"),
      // Template: AboutSection substitutes each card's title.
      detailsLabel: t("pageLinks.home.aboutDetails", { title: "{title}" }),
    },
    trustBadges: { srTitle: t("stats.srTrustBadges") },
    partners: {
      title: t("homePartners.title"),
      subtitle: t("homePartners.subtitle"),
      srTitle: t("homePartners.srTitle"),
    },
    faq: { title: t("homeFaq.title"), subtitle: t("homeFaq.subtitle") },
    blog: { title: t("section.blogTips"), subtitle: t("section.blogSubtitle") },
    showroom: {
      title: t("section.visitShowroom"),
      appointmentPrefix: t("showroomPage.appointmentPrefix"),
      appointmentBold: t("showroomPage.appointmentBold"),
      bookAppointment: t("cta.bookAppointment"),
    },
    // AnswerBlockSection translations — same defensive pattern as
    // app/[locale]/services/page.tsx (PR #70 fix-forward for the
    // 2026-05-27T1930Z next-intl postmortem). When a locale lacks the
    // namespaced key, next-intl returns the key string (e.g.
    // `section.whatDoesRenoStarsDo`) instead of throwing. Detect that and
    // return null so HomePage skips rendering — better than shipping
    // `section.whatDoesRenoStarsDo` as an h2 heading on the homepage of
    // the 6 deferred locales (tl/vi/pa/fa/ar/hi). Verified live 2026-05-28
    // §7 monitoring caught the leak on those 6 locales.
    answerBlock: (() => {
      const lookup = (key: string): string | null => {
        const value = t(`section.${key}` as 'section.whatDoesRenoStarsDo');
        if (value === `section.${key}`) return null;
        return value;
      };
      // renoStarsAnswerTemplate / viewServiceLink carry {year}/{service} ICU
      // placeholders that AnswerBlockSection substitutes via .replace(). Feed
      // each placeholder back as its own value so next-intl formats without a
      // FORMATTING_ERROR (fatal in dev per i18n/request.ts) while leaving the
      // literal token intact for the component to replace.
      const templated = (raw: string, key: string) => (raw === `section.${key}` ? null : raw);
      const question = lookup('whatDoesRenoStarsDo');
      const answer = templated(t('section.renoStarsAnswerTemplate', { year: '{year}' }), 'renoStarsAnswerTemplate');
      const servicesTitle = lookup('servicesWeCover');
      const viewServiceLabel = templated(t('section.viewServiceLink', { service: '{service}' }), 'viewServiceLink');
      if (!question || !answer || !servicesTitle || !viewServiceLabel) return null;
      return { question, answer, servicesTitle, viewServiceLabel };
    })(),
    contact: {
      title: t("section.getInTouch"),
      subtitle: t("section.contactSubtitle"),
      phone: t("label.phone"),
      email: t("label.email"),
      serviceAreas: t("section.serviceAreas"),
      mapTitle: t("footer.mapLocation"),
    },
  };

  const breadcrumbs = [{ name: t("nav.home"), url: `/${locale}/` }];

  const faqSchemaItems = localizedFaqs.map((f) => ({ question: f.question, answer: f.answer }));

  return (
    <ClientMessages ns={['cta', 'form', 'modal']}>
      <BreadcrumbSchema items={breadcrumbs} locale={locale} />
      <FAQSchema faqs={faqSchemaItems} locale={locale} />
      <HomePage
        locale={locale}
        company={company}
        // DI-15: service card copy is DB text ("typical investment $25K–$150K");
        // filtered here, the database is untouched.
        services={services.filter(s => s.showOnServicesPage !== false).map((sv) => stripPriceDeep(sv))}
        googleReviews={googleReviews}
        gallery={galleryProjects}
        trustBadges={localizedBadges}
        partners={localizedPartners}
        faqs={localizedFaqs}
        blogPosts={localizedBlogPosts}
        showroom={localizedShowroom}
        areasList={areasList}
        aboutItems={aboutItems}
        stats={stats}
        translations={translations}
      />
    </ClientMessages>
  );
}
