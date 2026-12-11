import React from 'react';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { describe, it, expect, vi } from 'vitest';
import { renderToStaticMarkup } from 'react-dom/server';

/**
 * Site-polish A-5: compact footer (report.md §6.1 + Captain's A-5 rules).
 * The compact footer renders only when the layout passes `compact`, which it
 * does everywhere except the 14 SEO TEST A pages (legacy footer, byte-identical).
 */

vi.mock('@/components/OptimizedImage', () => ({ default: () => null }));
vi.mock('@/navigation', () => ({
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  Link: ({ children, locale: _l, ...props }: any) => React.createElement('a', props, children),
  redirect: vi.fn(),
  usePathname: () => '/about',
  useRouter: () => ({}),
  getPathname: () => '/',
}));

import Footer from '@/components/Footer';
import FooterCompact from '@/components/FooterCompact';
import { locales } from '@/i18n/config';
import type { FooterCompactLabels } from '@/components/FooterCompact';
import type { Company, SocialLink } from '@/lib/types';

const company = {
  name: 'Reno Stars', phone: '778-960-7999', email: 'info@reno-stars.com', address: 'Richmond, BC',
  yearsExperience: 20, projectsCompleted: '900+', liabilityCoverage: '$5M', foundingYear: 2021,
} as unknown as Company;

const PLATFORMS = ['facebook', 'instagram', 'youtube', 'linkedin', 'tiktok', 'reddit', 'twitter', 'xiaohongshu', 'wechat', 'whatsapp'];
const socialLinks = PLATFORMS.map((p) => ({ platform: p, url: `https://example.com/${p}`, label: `Label ${p}` })) as unknown as SocialLink[];
const services = ['kitchen', 'bathroom', 'whole-house', 'basement', 'cabinet', 'commercial', 'realtor', 'poly-b']
  .map((slug) => ({ slug, title: { en: slug } }));
const areas = [
  { slug: 'vancouver', name: { en: 'Vancouver' } },
  { slug: 'maple-ridge', name: { en: 'Maple Ridge' } },
  { slug: 'west-vancouver', name: { en: 'West Vancouver' } },
];

const labels: FooterCompactLabels = {
  company: 'Company',
  allServices: 'All services →',
  trustLine: 'Licensed · WCB · $5M CGL · 900+ projects · Since 2021',
  member: 'Member: Vancouver Construction Network',
  freeQuote: 'Get a Free Quote',
  languages: 'Languages',
  social: 'Social media',
};

// <Footer compact> renders <FooterCompact> through next/dynamic, which a static
// render cannot resolve — so the compact markup is rendered directly here, and
// the delegation is asserted from source below.
function render(compact?: FooterCompactLabels): string {
  /* eslint-disable @typescript-eslint/no-explicit-any */
  return renderToStaticMarkup(compact
    ? <FooterCompact company={company} socialLinks={socialLinks} services={services as any} areas={areas as any} labels={compact} />
    : <Footer company={company} socialLinks={socialLinks} services={services as any} areas={areas as any} />);
  /* eslint-enable @typescript-eslint/no-explicit-any */
}

describe('compact footer (A-5)', () => {
  const html = render(labels);

  it('has no Showroom link and no showroom address', () => {
    expect(html).not.toContain('/showroom');
    expect(html).not.toContain('Richmond, BC');
  });

  it('shows the trust line and never "Fully Insured"', () => {
    const text = html.replace(/<[^>]+>/g, '');
    expect(text).toContain('Licensed · WCB · $5M CGL · 900+ projects · Since 2021');
    expect(html).not.toMatch(/fully insured/i);
    expect(html).not.toContain('footer.licensedInsured');
  });

  it('keeps every social icon with its href and aria-label, on its own row', () => {
    for (const p of PLATFORMS) expect(html).toContain(`aria-label="Label ${p}"`);
    for (const p of PLATFORMS.filter((x) => x !== 'wechat')) expect(html).toContain(`href="https://example.com/${p}"`);
    const socialNav = html.match(/<div role="group" aria-label="Social media"[^]*?<\/div><\/div>/)?.[0] ?? '';
    expect(socialNav).toContain('grid-template-columns:repeat(10, minmax(0, 2.25rem))');
    expect(socialNav).not.toContain('hrefLang');
  });

  it('language row lists language names only, in its own nav', () => {
    const langNav = html.match(/<div role="group" aria-label="Languages"[^]*?<\/ul><\/div>/)?.[0] ?? '';
    for (const name of ['English', '简体中文', '繁體中文', '한국어', 'العربية', 'Русский']) expect(langNav).toContain(name);
    expect(langNav).toContain('aria-current="true"'); // current locale (en) is plain text
    expect(langNav).toContain('hrefLang="zh"');
    expect(langNav).not.toMatch(/<svg/);
    expect(langNav).not.toContain('Label ');
  });

  it('never breaks a two-word city name', () => {
    expect(html).toMatch(/<li class="[^"]*whitespace-nowrap[^"]*"><a href="\/areas\/maple-ridge"/);
    expect(html).toMatch(/<li class="[^"]*whitespace-nowrap[^"]*"><a href="\/areas\/west-vancouver"/);
  });

  it('lists the six core services plus "All services"', () => {
    for (const s of ['kitchen', 'bathroom', 'whole-house', 'basement', 'cabinet', 'commercial']) {
      expect(html).toContain(`href="/services/${s}"`);
    }
    expect(html).not.toContain('href="/services/realtor"');
    expect(html).toMatch(/href="\/services"[^>]*>All services →<\/a>/);
  });

  it('keeps the partner backlink in the bottom bar', () => {
    expect(html).toContain('href="https://vancouverconstructionnetwork.com/directory/listing/reno-stars"');
    expect(html).toContain('Member: Vancouver Construction Network');
  });

  it('adds no <nav> landmark (the header stays the only one)', () => {
    expect(html).not.toContain('<nav');
  });

  it('drops the pages whose inbound now comes from body links', () => {
    expect(html).not.toContain('href="/transparent-pricing"');
    expect(html).not.toContain('href="/renovation-near-me"');
  });
});

describe('trust line rendering (A-5 review fix)', () => {
  const trust = (line: string) => {
    const html = render({ ...labels, trustLine: line });
    return html.match(/<p class="text-sm text-white\/70">([^]*?)<\/p>/)![1];
  };

  it('renders five unbreakable segments with "·" kept at the end of the one before', () => {
    const p = trust(labels.trustLine);
    const segs = [...p.matchAll(/<span class="whitespace-nowrap">([^]*?)<\/span>/g)].map((m) => m[1]);
    expect(segs).toEqual(['Licensed ·', 'WCB ·', '$5M CGL ·', '900+ projects ·', 'Since 2021']);
    // Breaks happen only on the spaces between segments, never before a "·".
    expect(p.replace(/<span class="whitespace-nowrap">[^]*?<\/span>/g, '')).toBe('    ');
    expect(p).not.toContain('dir=');
  });

  it('isolates Latin/number runs as LTR in Arabic and Persian', () => {
    const ar = trust('مرخّصة · WCB · $5M CGL · 900+ مشروع · منذ 2021');
    for (const run of ['WCB', '$5M CGL', '900+', '2021']) expect(ar).toContain(`<span dir="ltr">${run}</span>`);
    expect(ar).toContain('<span dir="ltr">900+</span> مشروع ·');
    const fa = trust('دارای مجوز · WCB · $5M CGL · 900+ پروژه · از 2021');
    expect(fa).toContain('<span dir="ltr">900+</span> پروژه ·');
    expect(fa).toContain('از <span dir="ltr">2021</span>');
  });

  it('leaves left-to-right locales as plain text (no bidi spans, no control characters)', () => {
    for (const line of ['持牌经营 · WCB · $5M CGL · 900+ 个项目 · 始于 2021 年', 'Có giấy phép · WCB · $5M CGL · 900+ dự án · Từ 2021']) {
      const p = trust(line);
      expect(p).not.toContain('dir=');
      expect(p.replace(/<[^>]+>/g, '')).toBe(line);
    }
    expect(trust(labels.trustLine)).not.toMatch(/[‎‏‪-‮⁦-⁩]/);
  });
});

describe('legacy footer (TEST A pages) is untouched', () => {
  it('without `compact` it still renders the old quick links and showroom', () => {
    const legacy = render();
    expect(legacy).toContain('href="/showroom"');
    expect(legacy).toContain('href="/transparent-pricing"');
    expect(legacy).toContain('footer.licensedInsured');
  });

  it('<Footer> delegates to the dynamically loaded compact footer when `compact` is set', () => {
    const src = readFileSync(path.join(process.cwd(), 'components/Footer.tsx'), 'utf8');
    expect(src).toContain("const FooterCompact = dynamic(() => import('@/components/FooterCompact'));");
    expect(src).toMatch(/if \(compact\) \{\s*return \(\s*<FooterCompact/);
  });

  it('the layout passes `compact` only off the TEST A paths', () => {
    const src = readFileSync(path.join(process.cwd(), 'app/[locale]/layout.tsx'), 'utf8');
    expect(src).toContain('const footerCompact = testA ? undefined : await buildFooterCompactLabels(');
    expect(src).toContain('{...(footerCompact ? { compact: footerCompact } : {})}');
  });
});

describe('body inbound for pages the footer stopped linking', () => {
  const read = (p: string) => readFileSync(path.join(process.cwd(), p), 'utf8');
  it('/transparent-pricing/ is linked from /workflow/ and /financing/', () => {
    expect(read('components/pages/ProcessPage.tsx')).toContain('href="/transparent-pricing"');
    expect(read('components/pages/FinancingPage.tsx')).toContain('href="/transparent-pricing"');
  });
  it('/renovation-near-me/ is linked from /areas/ and the homepage areas block', () => {
    expect(read('components/pages/AreasPage.tsx')).toContain('href="/renovation-near-me"');
    expect(read('components/home/AreasLinkSection.tsx')).toContain('href="/renovation-near-me"');
  });
});

describe('footerCompact messages', () => {
  it.each([...locales])('%s has a trust line with the frozen figures as placeholders', (loc) => {
    const m = JSON.parse(readFileSync(path.join(process.cwd(), 'messages', loc, 'footerCompact.json'), 'utf8'));
    const line: string = m.footerCompact.trustLine;
    for (const ph of ['{liability}', '{projects}', '{year}', 'WCB', 'CGL']) expect(line).toContain(ph);
    expect(line).not.toMatch(/fully insured/i);
  });
});
