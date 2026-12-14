import { getBaseUrl, SITE_NAME } from '@/lib/utils';
import {
  getCompanyFromDb,
  getServicesFromDb,
  getServiceAreasFromDb,
  getBlogPostsFromDb,
} from '@/lib/db/queries';
import { COMPANY_STATS, getYearsExperience } from '@/lib/company-config';
import { buildCompanyFactLines, SERVED_CITIES_WITHOUT_AREA_PAGE, servedCityNames } from '@/lib/seo/llms-shared';
import { getGoogleReviews } from '@/lib/google-reviews';
import { COST_GUIDES } from '@/lib/seo/cost-guides';
import { BLOG_SLUGS_REDIRECTED_TO_GUIDES } from '@/lib/seo/blog-guide-redirects';

/**
 * /llms-full.txt — the comprehensive companion to the curated /llms.txt.
 *
 * llms.txt is a short, curated index (generated at app/llms.txt/route.ts from
 * the same config/DB sources since 2026-07-09). This route is the
 * "full" variant of the llms.txt convention: a single, always-fresh Markdown
 * document that gives AI answer engines (ChatGPT, Perplexity, Google AI
 * Overviews, Claude) the WHOLE catalog in one fetch — every service with its
 * description, every service area, every cost guide, and the entire blog
 * library with per-article summaries. Generated from the DB so it never drifts.
 *
 * English only: llms.txt is English-primary and the hreflang graph already
 * exposes localized URLs; duplicating the full catalog ×14 locales here would
 * bloat the file for no citation benefit.
 */
export const revalidate = 604800; // 7d — matches sitemap/feed ISR cadence.

const STRIP_HTML = /<[^>]+>/g;

function clean(s: string | undefined | null): string {
  return (s ?? '').replace(STRIP_HTML, ' ').replace(/\s+/g, ' ').trim();
}

/** Blog slugs left out of the "Blog Articles" list (see the note in GET): every
 *  blog post that 308-redirects to a cost guide (lib/seo/blog-guide-redirects.ts),
 *  the same set the sitemap already leaves out. */
export const LLMS_FULL_EXCLUDED_BLOG_SLUGS: ReadonlySet<string> = BLOG_SLUGS_REDIRECTED_TO_GUIDES;

export async function GET(): Promise<Response> {
  const base = getBaseUrl();
  const [company, services, areas, posts, googleRating] = await Promise.all([
    getCompanyFromDb(),
    getServicesFromDb(),
    getServiceAreasFromDb(),
    getBlogPostsFromDb(),
    getGoogleReviews(),
  ]);

  // A transient DB failure makes safeQuery return [] — refusing to render
  // (503, uncached) beats baking "Service Cities: 0" into the ISR entry for
  // a week and feeding it to AI crawlers.
  if (areas.length === 0 || services.length === 0) {
    return new Response('llms.txt temporarily unavailable', {
      status: 503,
      headers: { 'Cache-Control': 'no-store' },
    });
  }

  const years = getYearsExperience();
  const en = base + '/en';
  const areaNames = areas.map((a) => clean(a.name?.en) || a.slug);
  const servedCount = servedCityNames(areaNames).length;
  const unpagedCities = SERVED_CITIES_WITHOUT_AREA_PAGE.filter((c) => !areaNames.includes(c));

  const header = [
    `# ${SITE_NAME} Construction Inc. — Full Reference`,
    `> Comprehensive machine-readable reference for ${SITE_NAME}, a Metro Vancouver renovation contractor. Founded ${COMPANY_STATS.companyFoundingYear}; team brings ${years}+ years of prior renovation industry experience. This is the full companion to /llms.txt.`,
    '',
    '## Company',
    ...buildCompanyFactLines(company, servedCount, googleRating, base),
  ].join('\n');

  const serviceBlock = [
    '',
    `## Services (${services.filter((s) => s.showOnServicesPage !== false).length})`,
    ...services
      .filter((s) => s.showOnServicesPage !== false)
      .map((s) => {
        const desc = clean(s.long_description?.en) || clean(s.description?.en);
        return `### ${clean(s.title?.en) || s.slug}\n${desc}\nURL: ${en}/services/${s.slug}/`;
      }),
  ].join('\n');

  const areaBlock = [
    '',
    `## Service Areas (${servedCount})`,
    ...areas.map((a) => `- ${clean(a.name?.en) || a.slug}: ${en}/areas/${a.slug}/`),
    ...unpagedCities.map((c) => `- ${c} (served; no dedicated area page)`),
  ].join('\n');

  const guideBlock = [
    '',
    '## Cost Guides (real project data)',
    ...COST_GUIDES.map((g) => `- ${g.label}: ${en}/guides/${g.slug}/`),
  ].join('\n');

  // Posts that 308-redirect to a cost guide are not listed: each entry sent AI
  // crawlers to a redirect, and the complete-guide one carried a stale "100+
  // projects" summary (2026-12-08 fact fix 5.2, extended to all 7 in review S7).
  // The count in the heading follows the filtered list.
  const listedPosts = posts.filter((p) => !LLMS_FULL_EXCLUDED_BLOG_SLUGS.has(p.slug));
  const blogBlock = [
    '',
    `## Blog Articles (${listedPosts.length})`,
    ...listedPosts.map((p) => {
      const title = clean(p.title?.en) || p.slug;
      const summary = clean(p.excerpt?.en);
      const url = `${en}/blog/${p.slug}/`;
      return summary ? `- [${title}](${url}) — ${summary}` : `- [${title}](${url})`;
    }),
  ].join('\n');

  const body = [header, serviceBlock, areaBlock, guideBlock, blogBlock, ''].join('\n');

  return new Response(body, {
    headers: {
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'public, max-age=3600, s-maxage=3600',
    },
  });
}
