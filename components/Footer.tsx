'use client';

import OptimizedImage from '@/components/OptimizedImage';
import { Phone, Mail, MapPin, Star, Shield } from 'lucide-react';
import { useMemo, useState, useCallback, useRef } from 'react';
import { useTranslations, useLocale } from 'next-intl';
import { Link } from '@/navigation';
import type { Company, SocialLink, Service, ServiceArea } from '@/lib/types';
import type { Locale } from '@/i18n/config';
import { pickLocale } from '@/lib/utils';
// The footer sits on a navy background, so its gold must stay bright (the
// AA-darkened GOLD is for light backgrounds). Alias GOLD_ON_DARK → GOLD so every
// gold accent in this file uses the bright variant without per-line changes.
import { NAVY, GOLD_ON_DARK as GOLD } from '@/lib/theme';
import { WORKSAFE_BC_LOGO } from '@/lib/data';
import { HAS_AWARDS } from '@/lib/awards';
import { CAREERS_OPEN } from '@/lib/careers';
import PhoneLink from '@/components/PhoneLink';
import { SocialIcons, WechatModal, wechatId } from '@/components/footer/social';
import FooterCompact, { type FooterCompactLabels } from '@/components/FooterCompact';

// SSOT moved to lib/company-config (WECHAT_ID); re-exported for existing importers.
export { wechatId };

interface FooterProps {
  company: Company;
  socialLinks: SocialLink[];
  // Footer renders only slug + title/name. The layout passes slimmed projections
  // (minimalLocalized) so the rich, all-locale Service/ServiceArea rows are not
  // serialized into the client RSC flight payload.
  services: Pick<Service, 'slug' | 'title'>[];
  areas: Pick<ServiceArea, 'slug' | 'name'>[];
  googleRating?: number;
  /** Drop the /careers quick link (lib/careers.ts). The layout leaves this prop
   *  OUT on the 14 TEST A pages so their props/HTML stay byte-identical. */
  hideCareersLink?: boolean;
  /** Site-polish A-5: server-translated labels for the compact footer. The
   *  layout passes this on every page EXCEPT the 14 SEO TEST A pages, which get
   *  no new prop and keep rendering the legacy footer below byte-for-byte. */
  compact?: FooterCompactLabels;
}

export default function Footer({ compact, ...props }: FooterProps) {
  if (compact) {
    return (
      <FooterCompact
        company={props.company}
        socialLinks={props.socialLinks}
        services={props.services}
        areas={props.areas}
        labels={compact}
      />
    );
  }
  return <LegacyFooter {...props} />;
}

function LegacyFooter({ company, socialLinks, services, areas, googleRating, hideCareersLink }: Omit<FooterProps, 'compact'>) {
  const t = useTranslations();
  const locale = useLocale() as Locale;
  const [wechatModalOpen, setWechatModalOpen] = useState(false);
  const wechatTriggerRef = useRef<HTMLButtonElement>(null);
  const toggleWechatModal = useCallback(() => setWechatModalOpen((prev) => !prev), []);
  // Map DB service slugs to the i18n services namespace. The DB only stores
  // EN/ZH titles, so for ja/ko/es pickLocale falls back to EN. Using the
  // services.{key}.title message gives true native titles in all 5 locales.
  const slugToServiceKey: Record<string, string> = {
    'kitchen': 'kitchen',
    'bathroom': 'bathroom',
    'whole-house': 'wholeHouse',
    'basement': 'basement',
    'cabinet': 'cabinet',
    'commercial': 'commercial',
    'realtor': 'realtor',
  };
  const localizedServices = useMemo(() => services.map((s) => {
    const messageKey = slugToServiceKey[s.slug];
    let title: string;
    try {
      title = messageKey ? t(`services.${messageKey}.title`) : pickLocale(s.title, locale);
    } catch {
      title = pickLocale(s.title, locale);
    }
    return { slug: s.slug, title };
  }), [services, locale, t]);

  const quickLinks = useMemo<Array<{ href: string; label: string; external?: boolean }>>(() => [
    { href: '/', label: t('nav.home') },
    { href: '/services', label: t('nav.services') },
    { href: '/projects', label: t('nav.projects') },
    { href: '/about', label: t('nav.about') },
    { href: '/showroom', label: t('nav.showroom') },
    { href: '/workflow', label: t('nav.process') },
    { href: '/design', label: t('nav.design') },
    { href: '/features', label: t('nav.features') },
    { href: '/reviews', label: t('nav.reviews') },
    { href: '/contact', label: t('nav.contact') },
    { href: '/blog', label: t('nav.blogAndNews') },
    { href: '/guides', label: t('nav.guides') },
    // 2026-05-04: removed sub-guide / budget-tier / comparison-page links
    // from footer per user request — clutter without proportional click yield.
    // The /guides/ hub (above) is now the single entry point to those pages.
    { href: '/renovation-near-me', label: t('nav.renovationNearMe') },
    { href: '/financing', label: t('nav.financing') },
    { href: '/transparent-pricing', label: t('nav.transparentPricing') },
    // /awards/ is an empty archive until Reno Stars actually wins something
    // (lib/awards.ts). Linking a page that says "nothing listed here yet" from
    // every page in the site is worse than not linking it, so the quick link
    // appears with the first real entry — same switch that flips the page out
    // of `robots: noindex` and into the sitemap.
    ...(HAS_AWARDS ? [{ href: '/awards', label: t('nav.awards') }] : []),
    ...(CAREERS_OPEN || !hideCareersLink ? [{ href: '/careers', label: t('nav.careers') }] : []),
    { href: '/before-after', label: t('nav.beforeAfter') },
    // Network Partner backlink — Vancouver Construction Network directory listing.
    // Reciprocal dofollow footer link for their partner program (badge + higher
    // directory placement). Added 2026-06-16.
    { href: 'https://vancouverconstructionnetwork.com/directory/listing/reno-stars', label: 'Vancouver Construction Network', external: true },
    // supply.reno-stars.com link removed 2026-05-22: subdomain is in a redirect
    // loop (307 → /ca → 307 → loop) and was flagged by Semrush as a broken
    // external link on all 14 homepage language variants. Re-add when the
    // supply site is operational and returns 200.
  ], [t, hideCareersLink]);

  const whyUsStats = useMemo(() => [
    { key: 'years', val: `${company.yearsExperience}+`, lbl: t('stats.yearsExperience') },
    { key: 'projects', val: company.projectsCompleted, lbl: t('stats.projectsCompleted') },
  ], [company, t]);

  return (
    <footer className="py-10" style={{ backgroundColor: NAVY }}>
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Main Footer Content */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-8 mb-8">
          {/* Brand & Social */}
          <div className="sm:col-span-2 lg:col-span-1">
            <OptimizedImage
              src={company.logo}
              alt={company.name}
              width={160}
              height={36}
              placeholder="empty"
              className="h-9 w-auto object-contain rounded bg-white/95 px-2 py-1 mb-3"
            />
            <p className="text-sm text-white/80 mb-4">{company.tagline}</p>
            <SocialIcons socialLinks={socialLinks} toggleWechatModal={toggleWechatModal} wechatId={wechatId} t={t} wechatTriggerRef={wechatTriggerRef} />
          </div>

          {/* Quick Links */}
          <div>
            <h2 className="text-white font-semibold text-sm mb-4">{t('footer.quickLinks')}</h2>
            <ul className="space-y-2">
              {quickLinks.map((link) =>
                link.external ? (
                  <li key={link.href}>
                    <a
                      href={link.href}
                      target="_blank"
                      rel="noopener"
                      className="text-sm text-white/80 hover:text-white transition-colors inline-flex items-center gap-1"
                    >
                      {link.label}
                      <span aria-hidden="true" className="text-xs" style={{ color: GOLD }}>↗</span>
                    </a>
                  </li>
                ) : (
                  <li key={link.href}>
                    <Link href={link.href as '/'} className="text-sm text-white/80 hover:text-white transition-colors">
                      {link.label}
                    </Link>
                  </li>
                )
              )}
            </ul>
          </div>

          {/* Services */}
          <div>
            <h2 className="text-white font-semibold text-sm mb-4">{t('nav.services')}</h2>
            <ul className="space-y-2">
              {localizedServices.map((service) => (
                <li key={service.slug}>
                  <Link href={`/services/${service.slug}` as '/'} className="text-sm text-white/80 hover:text-white transition-colors">
                    {service.title}
                  </Link>
                </li>
              ))}
            </ul>
          </div>

          {/* Contact */}
          <div>
            <h2 className="text-white font-semibold text-sm mb-4">{t('label.contact')}</h2>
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
              <p className="flex items-start gap-2 text-sm text-white/80">
                <MapPin className="w-4 h-4 mt-0.5 shrink-0" style={{ color: GOLD }} />
                <span>{company.address}</span>
              </p>
            </div>
            <div className="mt-4">
              <p className="text-xs text-white/70 mb-1.5">{t('footer.scanToConnect')}</p>
              <OptimizedImage src="/reno-stars-qr.png" alt={t('footer.scanToConnect')} width={96} height={96} placeholder="empty" className="rounded bg-white p-1" />
            </div>
          </div>

          {/* Quick Stats */}
          <div>
            <h2 className="text-white font-semibold text-sm mb-4">{t('section.whyUs')}</h2>
            <div className="space-y-2">
              {whyUsStats.map((stat) => (
                <div key={stat.key} className="flex items-center gap-2">
                  <span className="text-sm font-bold" style={{ color: GOLD }}>{stat.val}</span>
                  <span className="text-sm text-white/70">{stat.lbl}</span>
                </div>
              ))}
              <div className="flex items-center gap-1.5">
                <Shield className="w-4 h-4 shrink-0" style={{ color: GOLD }} />
                <span className="text-sm text-white/70">{t('stats.liabilityCoverage')}</span>
              </div>
              <div className="flex items-center gap-1.5">
                <OptimizedImage src={WORKSAFE_BC_LOGO} alt="WorkSafe BC certified contractor logo" width={320} height={61} placeholder="empty" className="h-4 w-auto object-contain rounded-sm" />
                <span className="text-sm text-white/70">{t('stats.wcbCoverage')}</span>
              </div>
              <div className="flex items-center gap-1.5" role="img" aria-label={`${googleRating ?? 5}/5 ${t('stats.rating')}`}>
                {[0, 1, 2, 3, 4].map((i) => (
                  <Star key={i} className="w-3.5 h-3.5" style={{ fill: GOLD, color: GOLD }} />
                ))}
                <span className="text-sm text-white/70 ml-0.5">{googleRating ? `${googleRating} ${t('stats.rating')}` : t('stats.rating')}</span>
              </div>
            </div>
          </div>
        </div>

        {/* Service Areas */}
        <div className="py-6 mb-6" style={{ borderTop: '1px solid rgba(255,255,255,0.08)', borderBottom: '1px solid rgba(255,255,255,0.08)' }}>
          <h2 className="text-sm font-bold uppercase tracking-wider mb-3" style={{ color: GOLD }}>
            {t('section.serviceAreas')}
          </h2>
          <div className="flex flex-wrap gap-x-2 gap-y-2 lg:gap-x-3">
            {areas.map((area) => (
              <Link
                key={area.slug}
                href={`/areas/${area.slug}` as '/'}
                className="text-sm text-white/80 hover:text-white transition-colors"
              >
                {pickLocale(area.name, locale)}
              </Link>
            ))}
          </div>
        </div>

        {/* Bottom Bar */}
        <div className="flex flex-col md:flex-row items-center justify-between gap-4 text-sm text-white/70">
          <p>&copy; {new Date().getFullYear()} {company.name}. {t('footer.allRights')}</p>
          <div className="flex items-center gap-4">
            <Link href="/privacy" className="hover:text-white transition-colors">{t('footer.privacyPolicy')}</Link>
            <Link href="/terms" className="hover:text-white transition-colors">{t('footer.termsOfService')}</Link>
            <p>{t('footer.licensedInsured')}</p>
          </div>
        </div>
      </div>

      {/* WeChat QR Code Modal */}
      {wechatModalOpen && (
        <WechatModal onClose={() => { setWechatModalOpen(false); wechatTriggerRef.current?.focus(); }} />
      )}
    </footer>
  );
}
