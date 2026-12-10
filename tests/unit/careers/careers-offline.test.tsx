import React from 'react';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { describe, it, expect, vi } from 'vitest';
import { renderToStaticMarkup } from 'react-dom/server';

/**
 * Careers page offline (owner 2026-12-09: not hiring, pay never approved).
 * lib/careers.ts CAREERS_OPEN=false must take /careers/ off the site everywhere
 * except the frozen footers of the 14 SEO TEST A pages.
 */

vi.mock('@/lib/db/queries', () => ({ getCompanyFromDb: vi.fn() }));
vi.mock('next/navigation', () => ({
  notFound: vi.fn(() => { throw new Error('NOT_FOUND'); }),
  usePathname: () => '/',
}));
vi.mock('@/components/OptimizedImage', () => ({ default: () => null }));
vi.mock('@/navigation', () => ({
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  Link: ({ children, ...props }: any) => React.createElement('a', props, children),
  redirect: vi.fn(),
  usePathname: () => '/',
  useRouter: () => ({}),
  getPathname: () => '/',
}));

import { CAREERS_OPEN } from '@/lib/careers';
import { STATIC_PAGES } from '@/lib/sitemap/config';
import Footer from '@/components/Footer';
import type { Company } from '@/lib/types';

const company = {
  name: 'Reno Stars', phone: '778-960-7999', email: 'info@reno-stars.com', address: 'Richmond, BC',
  yearsExperience: 20, projectsCompleted: '900+', foundingYear: 2021,
} as unknown as Company;

function renderFooter(extra: { hideCareersLink?: boolean }): string {
  // next-intl is mocked globally (tests/setup.ts): labels render as their keys.
  return renderToStaticMarkup(
    <Footer company={company} socialLinks={[]} services={[]} areas={[]} {...extra} />,
  );
}

describe('careers offline', () => {
  it('the switch is off', () => {
    expect(CAREERS_OPEN).toBe(false);
  });

  it('/careers is not in the sitemap static pages', () => {
    expect(STATIC_PAGES.map((p) => p.path)).not.toContain('/careers');
  });

  it('page and metadata both answer 404 (no JobPosting, no pay rendered)', async () => {
    const mod = await import('@/app/[locale]/careers/page');
    const params = Promise.resolve({ locale: 'en' });
    await expect(mod.default({ params })).rejects.toThrow('NOT_FOUND');
    await expect(mod.generateMetadata({ params })).rejects.toThrow('NOT_FOUND');
  });

  it('footer drops the careers link when the layout asks it to', () => {
    const html = renderFooter({ hideCareersLink: true });
    expect(html).toContain('href="/reviews"'); // the quick links did render
    expect(html).not.toContain('href="/careers"');
  });

  it('footer WITHOUT the prop (TEST A pages) is unchanged and still has the link', () => {
    expect(renderFooter({})).toContain('href="/careers"');
  });

  it('layout passes hideCareersLink only off the TEST A paths', () => {
    const src = readFileSync(path.join(process.cwd(), 'app/[locale]/layout.tsx'), 'utf8');
    expect(src).toContain('{...(CAREERS_OPEN || testA ? {} : { hideCareersLink: true })}');
  });
});
