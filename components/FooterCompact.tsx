'use client';

/**
 * Compact site footer (site-polish A-5, report.md §6.1).
 *
 * Rendered on every page EXCEPT the 14 SEO TEST A pages: the layout only passes
 * the `compact` labels prop off those paths, and <Footer> falls back to the
 * legacy markup when it is absent (see app/[locale]/layout.tsx).
 *
 * Every string that is not already in a SHELL namespace (nav, footer, label,
 * section, services) arrives pre-translated in `labels`, so this file adds
 * nothing to the client message payload that ships on all pages — including
 * the TEST A pages, whose RSC payload must not change.
 *
 * Captain's A-5 requirements that override the §6.1 mock:
 *  - no Showroom link and no showroom address block;
 *  - two-word city names never break across lines (whitespace-nowrap);
 *  - the language row shows language names only, and all social icons sit on
 *    their own row (none dropped, hrefs and aria-labels unchanged);
 *  - one plain trust line, with no "Fully Insured" wording.
 */
import OptimizedImage from '@/components/OptimizedImage';
import { Phone, Mail } from 'lucide-react';
import { useMemo, useState, useCallback, useRef } from 'react';
import { useTranslations, useLocale } from 'next-intl';
import { Link, usePathname } from '@/navigation';
import type { Company, SocialLink, Service, ServiceArea } from '@/lib/types';
import { locales, localeNames, type Locale } from '@/i18n/config';
import { pickLocale } from '@/lib/utils';
// Navy background: use the bright gold (see the note in components/Footer.tsx).
import { NAVY, GOLD_ON_DARK as GOLD } from '@/lib/theme';
import { CAREERS_OPEN } from '@/lib/careers';
import PhoneLink from '@/components/PhoneLink';
import { SocialIcons, WechatModal, socialIcons, wechatId } from '@/components/footer/social';

/** Server-translated strings (namespaces `footerCompact` and `cta`). */
export interface FooterCompactLabels {
  company: string;
  allServices: string;
  /** Already interpolated from COMPANY_STATS by the layout. */
  trustLine: string;
  /** "Member: Vancouver Construction Network" — the partner's reciprocal link. */
  member: string;
  freeQuote: string;
  languages: string;
  social: string;
}

interface FooterCompactProps {
  company: Company;
  socialLinks: SocialLink[];
  services: Pick<Service, 'slug' | 'title'>[];
  areas: Pick<ServiceArea, 'slug' | 'name'>[];
  labels: FooterCompactLabels;
}

/** The six core services, in display order → their `services.<key>` message. */
const CORE_SERVICES: ReadonlyArray<readonly [slug: string, messageKey: string]> = [
  ['kitchen', 'kitchen'],
  ['bathroom', 'bathroom'],
  ['whole-house', 'wholeHouse'],
  ['basement', 'basement'],
  ['cabinet', 'cabinet'],
  ['commercial', 'commercial'],
];

const PARTNER_URL = 'https://vancouverconstructionnetwork.com/directory/listing/reno-stars';

const LINK = 'text-sm text-white/80 hover:text-white transition-colors';
const HEADING = 'text-sm font-semibold uppercase tracking-wider mb-4';

export default function FooterCompact({ company, socialLinks, services, areas, labels }: FooterCompactProps) {
  const t = useTranslations();
  const locale = useLocale() as Locale;
  const pathname = usePathname();
  const [wechatModalOpen, setWechatModalOpen] = useState(false);
  const wechatTriggerRef = useRef<HTMLButtonElement>(null);
  const toggleWechatModal = useCallback(() => setWechatModalOpen((prev) => !prev), []);

  const coreServices = useMemo(() => {
    const present = new Set(services.map((s) => s.slug));
    return CORE_SERVICES
      .filter(([slug]) => present.has(slug))
      .map(([slug, key]) => ({ slug, title: t(`services.${key}.title`) }));
  }, [services, t]);

  const companyLinks = useMemo(() => [
    { href: '/about', label: t('nav.about') },
    { href: '/projects', label: t('nav.projects') },
    { href: '/reviews', label: t('nav.reviews') },
    { href: '/workflow', label: t('nav.process') },
    { href: '/guides', label: t('nav.guides') },
    { href: '/blog', label: t('nav.blogAndNews') },
    ...(CAREERS_OPEN ? [{ href: '/careers', label: t('nav.careers') }] : []),
  ], [t]);

  const socialCount = socialLinks.filter((s) => socialIcons[s.platform]).length;

  return (
    <footer className="py-10" style={{ backgroundColor: NAVY }}>
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-x-6 gap-y-8 mb-8">
          {/* Brand */}
          <div className="col-span-2 lg:col-span-1">
            <OptimizedImage
              src={company.logo}
              alt={company.name}
              width={160}
              height={36}
              placeholder="empty"
              className="h-9 w-auto object-contain rounded bg-white/95 px-2 py-1 mb-3"
            />
            <p className="text-sm text-white/80 mb-2">{company.tagline}</p>
            <p className="text-sm text-white/70">{labels.trustLine}</p>
          </div>

          {/* Services */}
          <div>
            <h2 className={HEADING} style={{ color: GOLD }}>{t('nav.services')}</h2>
            <ul className="space-y-2">
              {coreServices.map((s) => (
                <li key={s.slug}>
                  <Link href={`/services/${s.slug}` as '/'} className={LINK}>{s.title}</Link>
                </li>
              ))}
              <li>
                <Link href="/services" className={LINK}>{labels.allServices}</Link>
              </li>
            </ul>
          </div>

          {/* Company */}
          <div>
            <h2 className={HEADING} style={{ color: GOLD }}>{labels.company}</h2>
            <ul className="space-y-2">
              {companyLinks.map((l) => (
                <li key={l.href}>
                  <Link href={l.href as '/'} className={LINK}>{l.label}</Link>
                </li>
              ))}
            </ul>
          </div>

          {/* Contact */}
          <div className="col-span-2 lg:col-span-1">
            <h2 className={HEADING} style={{ color: GOLD }}>{t('label.contact')}</h2>
            <div className="space-y-3">
              <PhoneLink
                href={`tel:${company.phone}`}
                phone={company.phone}
                trackingLocation="footer"
                className="flex items-center gap-2 text-sm text-white/80 hover:text-white transition-colors"
              >
                <Phone className="w-4 h-4 shrink-0" style={{ color: GOLD }} />
                {company.phone}
              </PhoneLink>
              <a
                href={`mailto:${company.email}`}
                className="flex items-center gap-2 text-sm text-white/80 hover:text-white transition-colors"
              >
                <Mail className="w-4 h-4 shrink-0" style={{ color: GOLD }} />
                {company.email}
              </a>
              <Link
                href="/contact"
                className="inline-block mt-1 px-4 py-2 rounded-lg text-sm font-semibold transition-opacity hover:opacity-90"
                style={{ backgroundColor: GOLD, color: NAVY }}
              >
                {labels.freeQuote}
              </Link>
            </div>
          </div>
        </div>

        {/* Social icons — their own row, every platform kept. On phones the
            row is a fixed grid whose cells shrink, so all icons stay on one line. */}
        <nav aria-label={labels.social} className="mb-5">
          <SocialIcons
            socialLinks={socialLinks}
            toggleWechatModal={toggleWechatModal}
            wechatId={wechatId}
            t={t}
            wechatTriggerRef={wechatTriggerRef}
            containerClassName="grid gap-1 sm:flex sm:flex-wrap sm:gap-2"
            containerStyle={{ gridTemplateColumns: `repeat(${socialCount}, minmax(0, 2.25rem))` }}
            itemClassName="aspect-square w-full sm:w-9 sm:h-9 rounded-lg flex items-center justify-center transition-all duration-200 hover:scale-110 group"
            iconClassName="w-4 h-4 sm:w-5 sm:h-5 text-white/70 group-hover:text-white transition-colors"
          />
        </nav>

        {/* Languages — names only. */}
        <nav aria-label={labels.languages} className="mb-6">
          <ul className="flex flex-wrap gap-x-4 gap-y-1">
            {locales.map((l) => (
              <li key={l} className="whitespace-nowrap">
                {l === locale ? (
                  <span lang={l} aria-current="true" className="text-sm font-semibold text-white">
                    {localeNames[l]}
                  </span>
                ) : (
                  <Link href={pathname || '/'} locale={l} hrefLang={l} lang={l} className={LINK}>
                    {localeNames[l]}
                  </Link>
                )}
              </li>
            ))}
          </ul>
        </nav>

        {/* Service areas — one row; multi-word city names never wrap internally. */}
        <div className="py-5 mb-6" style={{ borderTop: '1px solid rgba(255,255,255,0.08)', borderBottom: '1px solid rgba(255,255,255,0.08)' }}>
          <h2 className="inline text-sm font-semibold text-white mr-3">{t('section.serviceAreas')}</h2>
          <ul className="inline">
            {areas.map((area) => (
              <li key={area.slug} className="inline-block whitespace-nowrap mr-3 leading-7">
                <Link href={`/areas/${area.slug}` as '/'} className={LINK}>
                  {pickLocale(area.name, locale)}
                </Link>
              </li>
            ))}
          </ul>
        </div>

        {/* Bottom bar */}
        <div className="flex flex-col md:flex-row items-center justify-between gap-4 text-sm text-white/70">
          <p>&copy; {new Date().getFullYear()} {company.name}. {t('footer.allRights')}</p>
          <div className="flex flex-wrap items-center justify-center gap-x-4 gap-y-2">
            <Link href="/privacy" className="hover:text-white transition-colors">{t('footer.privacyPolicy')}</Link>
            <Link href="/terms" className="hover:text-white transition-colors">{t('footer.termsOfService')}</Link>
            {/* Network Partner backlink — reciprocal footer link for the
                Vancouver Construction Network partner program (added 2026-06-16). */}
            <a
              href={PARTNER_URL}
              target="_blank"
              rel="noopener"
              className="hover:text-white transition-colors inline-flex items-center gap-1"
            >
              {labels.member}
              <span aria-hidden="true" className="text-xs" style={{ color: GOLD }}>↗</span>
            </a>
          </div>
        </div>
      </div>

      {wechatModalOpen && (
        <WechatModal onClose={() => { setWechatModalOpen(false); wechatTriggerRef.current?.focus(); }} />
      )}
    </footer>
  );
}
