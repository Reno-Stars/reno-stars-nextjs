-- Site-wide fact corrections, batch 2 (request final_v4, 2026-12-08) — DATA half, part 6.
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-6-blog-footnotes.sql --dry-run   # rolls back; prints every hit with context (NOTICE lines)
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-6-blog-footnotes.sql
-- Rollback: scripts/migrations/2026-12-08-fact-fixes-6-blog-footnotes-rollback.sql
-- ON PRODUCTION: --dry-run FIRST, ALWAYS (review N3). Run it with --dry-run, read the NOTICE
-- lines, and only then run it for real. The per-field counts (2,315 fields) are from the
-- 2026-08-12 local snapshot; production may differ (posts edited or translated since). Any
-- mismatch makes a guard ABORT THE WHOLE FILE and nothing is written. Do NOT loosen a guard
-- to get past it: stop and report the NOTICE output. (Same rule as part 6b.)
--
-- G1 — the "About Reno Stars … since 2019" footnote -> 2021, in English AND in every
-- translation (13 languages; zh has none), 179 posts / 2,315 fields. The 2026-12-08 production export
-- holds exactly one footnote in each of those 2,315 fields.
-- Only the year inside the footnote sentence changes. v4 (DI-78): production stores the footnote as
-- HTML — <a href="/en/about/">About Reno Stars</a> — … since 2019 — not the markdown
-- [About Reno Stars](/en/about/) of the local snapshot, so the pattern now matches the HTML link:
--   (<a [^>]*href="/<locale>/about/?"[^>]*>…Reno Stars…</a>[^<\n]{0,200})2019   (26 fields: ۲۰۱۹)
--
-- Rows are located by SLUG (no row ids: the PR author has no production access).
-- Guards — any failure aborts the whole file (db-query runs it as ONE transaction):
--   * the slug exists exactly once;
--   * the old text occurs exactly once per listed field (counts from the 2026-08-12 snapshot);
--   * no single field holds more than the allowed number of occurrences;
--   * the new text does not already occur (so the rollback is an exact reverse);
--   * after the update the old text is gone and the new text occurs exactly as often;
--   * updated_at / content_updated_at are unchanged (sitemap <lastmod> must not move;
--     trigger on these tables: NOT confirmed on production — this guard catches one).
-- Only the listed sentences change; every other byte of each field is untouched.
--
-- BEFORE running — archive the rows (deploy step, done on production by the deploy
-- runner, not by the PR author):
--   \copy (SELECT id, slug, title_en, title_zh, excerpt_en, excerpt_zh, content_en, content_zh,
--                 meta_title_en, meta_title_zh, meta_description_en, meta_description_zh,
--                 localizations, meta_overrides, updated_at, content_updated_at
--            FROM blog_posts WHERE slug IN ('3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'aging-in-place-bathroom-renovation-vancouver-2026', 'aging-in-place-renovation-guide-bc', 'apartment-building-renovation-vancouver-2026', 'basement-renovation-delta-bc', 'basement-renovation-financing-bc-guide', 'basement-renovation-new-westminster-2026', 'basement-renovation-richmond-bc-2026', 'basement-renovation-vancouver-complete-guide', 'basement-renovation-west-vancouver-2026', 'basement-renovation-white-rock-2026', 'basement-renovations-burnaby-2026', 'basement-renovations-coquitlam-2026', 'basement-renovations-langley', 'basement-renovations-maple-ridge', 'basement-renovations-north-vancouver', 'basement-renovations-port-coquitlam-2026', 'basement-renovations-port-moody', 'basement-renovations-surrey', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'bathroom-renovation-coquitlam-bc-2026', 'bathroom-renovation-delta-bc-2026', 'bathroom-renovation-langley-2026', 'bathroom-renovation-maple-ridge-bc-2026', 'bathroom-renovation-new-westminster-2026', 'bathroom-renovation-planning-guide-vancouver', 'bathroom-renovation-port-coquitlam-2026', 'bathroom-renovation-surrey-bc-2026', 'bathroom-renovations-north-vancouver-2026', 'bathroom-renovations-west-vancouver-2026', 'bathroom-renovations-white-rock-bc-2026', 'bathtub-renovation-cost-vancouver', 'best-bathroom-tiles-vancouver-2026', 'best-flooring-options-vancouver-2026', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'best-time-to-renovate-in-vancouver', 'budget-friendly-kitchen-renovation-in-coquitlam', 'burnaby-bathroom-renovation-guide-2026', 'burnaby-bathroom-renovation-success', 'burnaby-home-renovation-case-study', 'burnaby-home-renovation-guide-2026', 'burnaby-renovation-cost-guide-2026', 'burnaby-townhouse-renovation-case-study', 'cabinet-refinishing-burnaby-cost-guide', 'cabinet-refinishing-coquitlam-cost-guide', 'cabinet-refinishing-delta-cost-guide', 'cabinet-refinishing-maple-ridge-cost-guide', 'cabinet-refinishing-new-westminster-cost-guide', 'cabinet-refinishing-north-vancouver-cost-guide', 'cabinet-refinishing-port-coquitlam-cost-guide', 'cabinet-refinishing-richmond-cost-guide', 'cabinet-refinishing-surrey-cost-guide', 'cabinet-refinishing-vancouver-cost-guide', 'cabinet-refinishing-west-vancouver-cost-guide', 'cabinet-refinishing-white-rock-cost-guide', 'cabinet-resurfacing-langley-cost-guide', 'cabinet-resurfacing-port-moody-cost-guide', 'commercial-warehouse-door-renovation-burnaby', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'condo-renovation-delta-bc-2026', 'condo-renovation-new-westminster-2026', 'condo-renovation-surrey-bc-2026', 'condo-vs-house-renovation-cost-vancouver', 'coquitlam-condo-renovation-case-study', 'coquitlam-home-renovation-case-study', 'coquitlam-home-renovation-guide-2026', 'custom-whole-house-renovation-in-vancouver', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'delta-townhouse-bathroom-renovation-case-study', 'dual-bathroom-renovation-with-unique-powder-room', 'duplex-renovation-vancouver-costs-permits-2026', 'exotic-style-kitchen-renovation-with-waterfall-island', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'hardwood-flooring-vancouver-installation-cost-2026', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'how-to-read-renovation-quote-line-items', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'kitchen-backsplash-cost-vancouver-2026', 'kitchen-bathroom-renovation-maple-ridge-2026', 'kitchen-bathroom-renovation-new-westminster-2026', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'kitchen-bathroom-renovation-port-moody-2026', 'kitchen-cabinet-colour-timeless-vancouver', 'kitchen-design-trends-vancouver-2026', 'kitchen-layout-planning-vancouver-2026', 'kitchen-lighting-design-vancouver-2026', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'kitchen-renovation-burnaby-2026', 'kitchen-renovation-coquitlam-bc-2026', 'kitchen-renovation-delta-bc-2026', 'kitchen-renovation-langley-bc-2026', 'kitchen-renovation-maple-ridge-bc-2026', 'kitchen-renovation-new-westminster-bc-2026', 'kitchen-renovation-north-vancouver-2026', 'kitchen-renovation-port-coquitlam-bc-2026', 'kitchen-renovation-port-moody-bc-2026', 'kitchen-renovation-richmond-bc-2026', 'kitchen-renovation-surrey-bc-2026', 'kitchen-renovation-vancouver-bc-2026', 'kitchen-renovation-west-vancouver-2026', 'kitchen-renovation-white-rock-2026', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'langley-home-renovation-guide-2026', 'langley-kitchen-renovation-waterfall-island', 'laundry-room-renovation-cost-vancouver-2026', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'maple-ridge-bathroom-renovation-case-study-2', 'maple-ridge-home-renovation-guide-2026', 'modern-kitchen-renovation-langley-case-study', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'multi-generational-home-renovation-vancouver-2026', 'new-westminster-home-renovation-guide-2026', 'office-renovation-vancouver-tenant-improvements-2026', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'port-coquitlam-home-renovation-guide-2026', 'powder-room-renovation-vancouver-cost-design-2026', 'pre-1980-home-renovation-vancouver-what-to-expect', 'pre-sale-renovation-burnaby-bc-2026', 'pre-sale-renovation-coquitlam-bc-2026', 'pre-sale-renovation-delta-bc-2026', 'pre-sale-renovation-langley-bc-2026', 'pre-sale-renovation-maple-ridge-bc-2026', 'pre-sale-renovation-new-westminster-bc-2026', 'pre-sale-renovation-north-vancouver-bc-2026', 'pre-sale-renovation-port-coquitlam-bc-2026', 'pre-sale-renovation-port-moody-bc-2026', 'pre-sale-renovation-richmond-bc-2026', 'pre-sale-renovation-surrey-bc-2026', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'pre-sale-renovation-west-vancouver-bc-2026', 'pre-sale-renovation-white-rock-bc-2026', 'quartz-vs-granite-countertops-vancouver-2026', 'range-hood-install-vancouver-2026', 'renovate-vs-move-vancouver-2026', 'renovation-financing-vancouver-heloc', 'renovation-permits-bc-guide', 'renovation-timeline-how-long-does-each-project-take', 'rental-property-renovation-vancouver-roi', 'restaurant-renovation-cost-vancouver', 'richmond-condo-renovation-case-study', 'richmond-whole-house-renovation-case-study', 'richmond-whole-house-renovation-case-study-2', 'richmond-whole-house-renovation-case-study-3', 'shower-renovation-cost-vancouver-2026', 'skin-lab-commercial-renovation-case-study', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'social-ready-condo-renovation-case-study', 'social-ready-kitchen-renovation-case-study', 'social-ready-kitchen-renovation-case-study-2', 'social-ready-kitchen-renovation-case-study-3', 'spring-renovation-checklist-vancouver-2026', 'strata-renovation-rules-vancouver', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'summer-renovation-vancouver-2026-best-projects', 'surrey-home-renovation-guide-2026', 'surrey-kitchen-renovation-case-study', 'surrey-renovation-permits-guide-2026', 'surrey-whole-house-renovation-case-study', 'toilet-renovation-cost-vancouver', 'townhouse-renovation-cost-vancouver-2026', 'toy-store-renovation-metrotown-case-study', 'transforming-one-bathroom-into-two-stylish-spaces', 'tub-vs-shower-vancouver-which-adds-more-value', 'two-bathroom-renovation-with-arched-doors-richmond', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'vancouver-home-renovation-guide-2026', 'vancouver-kitchen-renovation-case-study', 'vancouver-kitchen-renovation-case-study-2', 'vancouver-multiplex-laneway-renovation-guide-2026', 'vancouver-renovation-before-after-10-projects', 'vancouver-renovation-tax-credits-rebates-2026', 'vancouver-skin-lab-renovation-case-study', 'vancouver-skin-lab-renovation-case-study-2', 'vanity-renovation-cost-vancouver', 'west-vancouver-bathroom-renovation-case-study', 'west-vancouver-home-renovation-guide-2026', 'white-rock-home-renovation-guide-2026', 'whole-house-renovation-white-rock-2026'))
--     TO 'fact_fixes_6_pre_2026-12-08.csv' CSV HEADER
-- AFTER running — refresh the cache per blog slug (existing revalidate flow).
--
-- db-query prints "0 row(s) changed" for a DO block (a DO block returns no row count);
-- what changed is in the NOTICE lines, which db-query echoes as "NOTICE …" (listener added
-- 2026-12-08, review M1 — before that a dry-run showed none of them). Same output without
-- db-query: psql -v ON_ERROR_STOP=1, then  BEGIN; \i <this file>; ROLLBACK;

DO $$
DECLARE
  e record;
  f record;
  n int;
  tot_old int;
  tot_new int;
  pre_new int;
  per_max int;
  want_new int;
  k_on int;
  k_no int;
  ctx text;
  touched int := 0;
  r_slug text[] := '{}';
  r_upd timestamp[] := '{}';
  r_cupd timestamp[] := '{}';
  k int;
BEGIN
  FOR e IN SELECT * FROM (VALUES
    (1, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (3, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (4, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (5, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (6, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (7, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (8, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (9, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (10, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (11, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (12, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (13, 'G1', '3-piece-vs-4-piece-bathroom-renovation-cost-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (14, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (15, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (16, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (17, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (18, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (19, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (20, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (21, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (22, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (23, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (24, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (25, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (26, 'G1', 'aging-in-place-bathroom-renovation-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (27, 'G1', 'aging-in-place-renovation-guide-bc', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (28, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (29, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (30, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (31, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (32, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (33, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (34, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (35, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (36, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (37, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (38, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (39, 'G1', 'aging-in-place-renovation-guide-bc', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (40, 'G1', 'apartment-building-renovation-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (41, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (42, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (43, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (44, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (45, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (46, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (47, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (48, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (49, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (50, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (51, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (52, 'G1', 'apartment-building-renovation-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (53, 'G1', 'basement-renovation-delta-bc', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (54, 'G1', 'basement-renovation-delta-bc', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (55, 'G1', 'basement-renovation-delta-bc', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (56, 'G1', 'basement-renovation-delta-bc', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (57, 'G1', 'basement-renovation-delta-bc', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (58, 'G1', 'basement-renovation-delta-bc', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (59, 'G1', 'basement-renovation-delta-bc', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (60, 'G1', 'basement-renovation-delta-bc', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (61, 'G1', 'basement-renovation-delta-bc', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (62, 'G1', 'basement-renovation-delta-bc', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (63, 'G1', 'basement-renovation-delta-bc', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (64, 'G1', 'basement-renovation-delta-bc', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (65, 'G1', 'basement-renovation-delta-bc', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (66, 'G1', 'basement-renovation-financing-bc-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (67, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (68, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (69, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (70, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (71, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (72, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (73, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (74, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (75, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (76, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (77, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (78, 'G1', 'basement-renovation-financing-bc-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (79, 'G1', 'basement-renovation-new-westminster-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (80, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (81, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (82, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (83, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (84, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (85, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (86, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (87, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (88, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (89, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (90, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (91, 'G1', 'basement-renovation-new-westminster-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (92, 'G1', 'basement-renovation-richmond-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (93, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (94, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (95, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (96, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (97, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (98, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (99, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (100, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (101, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (102, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (103, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (104, 'G1', 'basement-renovation-richmond-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (105, 'G1', 'basement-renovation-vancouver-complete-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (106, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (107, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (108, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (109, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (110, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (111, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (112, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (113, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (114, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (115, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (116, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (117, 'G1', 'basement-renovation-vancouver-complete-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (118, 'G1', 'basement-renovation-west-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (119, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (120, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (121, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (122, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (123, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (124, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (125, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (126, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (127, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (128, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (129, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (130, 'G1', 'basement-renovation-west-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (131, 'G1', 'basement-renovation-white-rock-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (132, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (133, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (134, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (135, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (136, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (137, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (138, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (139, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (140, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (141, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (142, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (143, 'G1', 'basement-renovation-white-rock-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (144, 'G1', 'basement-renovations-burnaby-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (145, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (146, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (147, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (148, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (149, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (150, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (151, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (152, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (153, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (154, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (155, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (156, 'G1', 'basement-renovations-burnaby-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (157, 'G1', 'basement-renovations-coquitlam-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (158, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (159, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (160, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (161, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (162, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (163, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (164, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (165, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (166, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (167, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (168, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (169, 'G1', 'basement-renovations-coquitlam-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (170, 'G1', 'basement-renovations-langley', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (171, 'G1', 'basement-renovations-langley', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (172, 'G1', 'basement-renovations-langley', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (173, 'G1', 'basement-renovations-langley', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (174, 'G1', 'basement-renovations-langley', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (175, 'G1', 'basement-renovations-langley', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (176, 'G1', 'basement-renovations-langley', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (177, 'G1', 'basement-renovations-langley', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (178, 'G1', 'basement-renovations-langley', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (179, 'G1', 'basement-renovations-langley', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (180, 'G1', 'basement-renovations-langley', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (181, 'G1', 'basement-renovations-langley', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (182, 'G1', 'basement-renovations-langley', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (183, 'G1', 'basement-renovations-maple-ridge', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (184, 'G1', 'basement-renovations-maple-ridge', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (185, 'G1', 'basement-renovations-maple-ridge', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (186, 'G1', 'basement-renovations-maple-ridge', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (187, 'G1', 'basement-renovations-maple-ridge', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (188, 'G1', 'basement-renovations-maple-ridge', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (189, 'G1', 'basement-renovations-maple-ridge', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (190, 'G1', 'basement-renovations-maple-ridge', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (191, 'G1', 'basement-renovations-maple-ridge', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (192, 'G1', 'basement-renovations-maple-ridge', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (193, 'G1', 'basement-renovations-maple-ridge', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (194, 'G1', 'basement-renovations-maple-ridge', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (195, 'G1', 'basement-renovations-maple-ridge', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (196, 'G1', 'basement-renovations-north-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (197, 'G1', 'basement-renovations-north-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (198, 'G1', 'basement-renovations-north-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (199, 'G1', 'basement-renovations-north-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (200, 'G1', 'basement-renovations-north-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (201, 'G1', 'basement-renovations-north-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (202, 'G1', 'basement-renovations-north-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (203, 'G1', 'basement-renovations-north-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (204, 'G1', 'basement-renovations-north-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (205, 'G1', 'basement-renovations-north-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (206, 'G1', 'basement-renovations-north-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (207, 'G1', 'basement-renovations-north-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (208, 'G1', 'basement-renovations-north-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (209, 'G1', 'basement-renovations-port-coquitlam-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (210, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (211, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (212, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (213, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (214, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (215, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (216, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (217, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (218, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (219, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (220, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (221, 'G1', 'basement-renovations-port-coquitlam-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (222, 'G1', 'basement-renovations-port-moody', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (223, 'G1', 'basement-renovations-port-moody', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (224, 'G1', 'basement-renovations-port-moody', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (225, 'G1', 'basement-renovations-port-moody', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (226, 'G1', 'basement-renovations-port-moody', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (227, 'G1', 'basement-renovations-port-moody', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (228, 'G1', 'basement-renovations-port-moody', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (229, 'G1', 'basement-renovations-port-moody', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (230, 'G1', 'basement-renovations-port-moody', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (231, 'G1', 'basement-renovations-port-moody', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (232, 'G1', 'basement-renovations-port-moody', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (233, 'G1', 'basement-renovations-port-moody', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (234, 'G1', 'basement-renovations-port-moody', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (235, 'G1', 'basement-renovations-surrey', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (236, 'G1', 'basement-renovations-surrey', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (237, 'G1', 'basement-renovations-surrey', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (238, 'G1', 'basement-renovations-surrey', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (239, 'G1', 'basement-renovations-surrey', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (240, 'G1', 'basement-renovations-surrey', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (241, 'G1', 'basement-renovations-surrey', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (242, 'G1', 'basement-renovations-surrey', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (243, 'G1', 'basement-renovations-surrey', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (244, 'G1', 'basement-renovations-surrey', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (245, 'G1', 'basement-renovations-surrey', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (246, 'G1', 'basement-renovations-surrey', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (247, 'G1', 'basement-renovations-surrey', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (248, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (249, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (250, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (251, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (252, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (253, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (254, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (255, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (256, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (257, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (258, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (259, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (260, 'G1', 'bathroom-refresh-without-full-renovation-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (261, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (262, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (263, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (264, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (265, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (266, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (267, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (268, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (269, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (270, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (271, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (272, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (273, 'G1', 'bathroom-renovation-coquitlam-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (274, 'G1', 'bathroom-renovation-delta-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (275, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (276, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (277, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (278, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (279, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (280, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (281, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (282, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (283, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (284, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (285, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (286, 'G1', 'bathroom-renovation-delta-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (287, 'G1', 'bathroom-renovation-langley-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (288, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (289, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (290, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (291, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (292, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (293, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (294, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (295, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (296, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (297, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (298, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (299, 'G1', 'bathroom-renovation-langley-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (300, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (301, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (302, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (303, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (304, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (305, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (306, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (307, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (308, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (309, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (310, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (311, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (312, 'G1', 'bathroom-renovation-maple-ridge-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (313, 'G1', 'bathroom-renovation-new-westminster-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (314, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (315, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (316, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (317, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (318, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (319, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (320, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (321, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (322, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (323, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (324, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (325, 'G1', 'bathroom-renovation-new-westminster-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (326, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (327, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (328, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (329, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (330, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (331, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (332, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (333, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (334, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (335, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (336, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (337, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (338, 'G1', 'bathroom-renovation-planning-guide-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (339, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (340, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (341, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (342, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (343, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (344, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (345, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (346, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (347, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (348, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (349, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (350, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (351, 'G1', 'bathroom-renovation-port-coquitlam-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (352, 'G1', 'bathroom-renovation-surrey-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (353, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (354, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (355, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (356, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (357, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (358, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (359, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (360, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (361, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (362, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (363, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (364, 'G1', 'bathroom-renovation-surrey-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (365, 'G1', 'bathroom-renovations-north-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (366, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (367, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (368, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (369, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (370, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (371, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (372, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (373, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (374, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (375, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (376, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (377, 'G1', 'bathroom-renovations-north-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (378, 'G1', 'bathroom-renovations-west-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (379, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (380, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (381, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (382, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (383, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (384, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (385, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (386, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (387, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (388, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (389, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (390, 'G1', 'bathroom-renovations-west-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (391, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (392, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (393, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (394, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (395, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (396, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (397, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (398, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (399, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (400, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (401, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (402, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (403, 'G1', 'bathroom-renovations-white-rock-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (404, 'G1', 'bathtub-renovation-cost-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (405, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (406, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (407, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (408, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (409, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (410, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (411, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (412, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (413, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (414, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (415, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (416, 'G1', 'bathtub-renovation-cost-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (417, 'G1', 'best-bathroom-tiles-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (418, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (419, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (420, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (421, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (422, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (423, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (424, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (425, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (426, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (427, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (428, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (429, 'G1', 'best-bathroom-tiles-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (430, 'G1', 'best-flooring-options-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (431, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (432, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (433, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (434, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (435, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (436, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (437, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (438, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (439, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (440, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (441, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (442, 'G1', 'best-flooring-options-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (443, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (444, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (445, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (446, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (447, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (448, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (449, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (450, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (451, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (452, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (453, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (454, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (455, 'G1', 'best-kitchen-cabinets-vancouver-stock-vs-custom-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (456, 'G1', 'best-time-to-renovate-in-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (457, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (458, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (459, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (460, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (461, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (462, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (463, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (464, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (465, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (466, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (467, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (468, 'G1', 'best-time-to-renovate-in-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (469, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (470, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (471, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (472, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (473, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (474, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (475, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (476, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (477, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (478, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (479, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (480, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (481, 'G1', 'budget-friendly-kitchen-renovation-in-coquitlam', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (482, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (483, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (484, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (485, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (486, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (487, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (488, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (489, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (490, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (491, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (492, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (493, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (494, 'G1', 'burnaby-bathroom-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (495, 'G1', 'burnaby-bathroom-renovation-success', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (496, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (497, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (498, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (499, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (500, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (501, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (502, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (503, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (504, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (505, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (506, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (507, 'G1', 'burnaby-bathroom-renovation-success', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (508, 'G1', 'burnaby-home-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (509, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (510, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (511, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (512, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (513, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (514, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (515, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (516, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (517, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (518, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (519, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (520, 'G1', 'burnaby-home-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (521, 'G1', 'burnaby-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (522, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (523, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (524, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (525, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (526, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (527, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (528, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (529, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (530, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (531, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (532, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (533, 'G1', 'burnaby-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (534, 'G1', 'burnaby-renovation-cost-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (535, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (536, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (537, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (538, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (539, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (540, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (541, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (542, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (543, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (544, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (545, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (546, 'G1', 'burnaby-renovation-cost-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (547, 'G1', 'burnaby-townhouse-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (548, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (549, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (550, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (551, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (552, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (553, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (554, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (555, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (556, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (557, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (558, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (559, 'G1', 'burnaby-townhouse-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (560, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (561, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (562, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (563, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (564, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (565, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (566, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (567, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (568, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (569, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (570, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (571, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (572, 'G1', 'cabinet-refinishing-burnaby-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (573, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (574, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (575, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (576, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (577, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (578, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (579, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (580, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (581, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (582, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (583, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (584, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (585, 'G1', 'cabinet-refinishing-coquitlam-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (586, 'G1', 'cabinet-refinishing-delta-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (587, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (588, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (589, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (590, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (591, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (592, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (593, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (594, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (595, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (596, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (597, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (598, 'G1', 'cabinet-refinishing-delta-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (599, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (600, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (601, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (602, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (603, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (604, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (605, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (606, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (607, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (608, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (609, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (610, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (611, 'G1', 'cabinet-refinishing-maple-ridge-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (612, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (613, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (614, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (615, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (616, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (617, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (618, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (619, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (620, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (621, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (622, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (623, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (624, 'G1', 'cabinet-refinishing-new-westminster-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (625, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (626, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (627, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (628, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (629, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (630, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (631, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (632, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (633, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (634, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (635, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (636, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (637, 'G1', 'cabinet-refinishing-north-vancouver-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (638, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (639, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (640, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (641, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (642, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (643, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (644, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (645, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (646, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (647, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (648, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (649, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (650, 'G1', 'cabinet-refinishing-port-coquitlam-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (651, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (652, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (653, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (654, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (655, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (656, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (657, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (658, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (659, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (660, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (661, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (662, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (663, 'G1', 'cabinet-refinishing-richmond-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (664, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (665, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (666, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (667, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (668, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (669, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (670, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (671, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (672, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (673, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (674, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (675, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (676, 'G1', 'cabinet-refinishing-surrey-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (677, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (678, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (679, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (680, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (681, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (682, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (683, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (684, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (685, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (686, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (687, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (688, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (689, 'G1', 'cabinet-refinishing-vancouver-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (690, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (691, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (692, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (693, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (694, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (695, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (696, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (697, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (698, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (699, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (700, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (701, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (702, 'G1', 'cabinet-refinishing-west-vancouver-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (703, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (704, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (705, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (706, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (707, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (708, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (709, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (710, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (711, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (712, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (713, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (714, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (715, 'G1', 'cabinet-refinishing-white-rock-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (716, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (717, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (718, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (719, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (720, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (721, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (722, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (723, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (724, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (725, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (726, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (727, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (728, 'G1', 'cabinet-resurfacing-langley-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (729, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (730, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (731, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (732, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (733, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (734, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (735, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (736, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (737, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (738, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (739, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (740, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (741, 'G1', 'cabinet-resurfacing-port-moody-cost-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (742, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (743, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (744, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (745, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (746, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (747, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (748, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (749, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (750, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (751, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (752, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (753, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (754, 'G1', 'commercial-warehouse-door-renovation-burnaby', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (755, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (756, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (757, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (758, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (759, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (760, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (761, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (762, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (763, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (764, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (765, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (766, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (767, 'G1', 'condo-kitchen-renovation-vancouver-space-saving-ideas', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (768, 'G1', 'condo-renovation-delta-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (769, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (770, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (771, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (772, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (773, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (774, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (775, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (776, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (777, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (778, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (779, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (780, 'G1', 'condo-renovation-delta-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (781, 'G1', 'condo-renovation-new-westminster-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (782, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (783, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (784, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (785, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (786, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (787, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (788, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (789, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (790, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (791, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (792, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (793, 'G1', 'condo-renovation-new-westminster-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (794, 'G1', 'condo-renovation-surrey-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (795, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (796, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (797, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (798, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (799, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (800, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (801, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (802, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (803, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (804, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (805, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (806, 'G1', 'condo-renovation-surrey-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (807, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (808, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (809, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (810, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (811, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (812, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (813, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (814, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (815, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (816, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (817, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (818, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (819, 'G1', 'condo-vs-house-renovation-cost-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (820, 'G1', 'coquitlam-condo-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (821, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (822, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (823, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (824, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (825, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (826, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (827, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (828, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (829, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (830, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (831, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (832, 'G1', 'coquitlam-condo-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (833, 'G1', 'coquitlam-home-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (834, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (835, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (836, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (837, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (838, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (839, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (840, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (841, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (842, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (843, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (844, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (845, 'G1', 'coquitlam-home-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (846, 'G1', 'coquitlam-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (847, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (848, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (849, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (850, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (851, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (852, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (853, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (854, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (855, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (856, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (857, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (858, 'G1', 'coquitlam-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (859, 'G1', 'custom-whole-house-renovation-in-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (860, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (861, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (862, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (863, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (864, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (865, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (866, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (867, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (868, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (869, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (870, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (871, 'G1', 'custom-whole-house-renovation-in-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (872, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (873, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (874, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (875, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (876, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (877, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (878, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (879, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (880, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (881, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (882, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (883, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (884, 'G1', 'daughters-bathroom-renovation-with-gray-tiles-and-black-fixtures', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (885, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (886, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (887, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (888, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (889, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (890, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (891, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (892, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (893, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (894, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (895, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (896, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (897, 'G1', 'delta-townhouse-bathroom-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (898, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (899, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (900, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (901, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (902, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (903, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (904, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (905, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (906, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (907, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (908, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (909, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (910, 'G1', 'dual-bathroom-renovation-with-unique-powder-room', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (911, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (912, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (913, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (914, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (915, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (916, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (917, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (918, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (919, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (920, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (921, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (922, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (923, 'G1', 'duplex-renovation-vancouver-costs-permits-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (924, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (925, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (926, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (927, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (928, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (929, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (930, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (931, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (932, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (933, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (934, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (935, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (936, 'G1', 'exotic-style-kitchen-renovation-with-waterfall-island', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (937, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (938, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (939, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (940, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (941, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (942, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (943, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (944, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (945, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (946, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (947, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (948, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (949, 'G1', 'glass-shower-doors-vancouver-frameless-semi-frameless-sliding', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (950, 'G1', 'hardwood-flooring-vancouver-installation-cost-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (951, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (952, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (953, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (954, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (955, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (956, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (957, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (958, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (959, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (960, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (961, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (962, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (963, 'G1', 'hardwood-vs-laminate-vs-lvp-flooring-vancouver-comparison', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (964, 'G1', 'how-to-read-renovation-quote-line-items', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (965, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (966, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (967, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (968, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (969, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (970, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (971, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (972, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (973, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (974, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (975, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (976, 'G1', 'how-to-read-renovation-quote-line-items', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (977, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (978, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (979, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (980, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (981, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (982, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (983, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (984, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (985, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (986, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (987, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (988, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (989, 'G1', 'ikea-sektion-vs-custom-kitchen-cabinets-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (990, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (991, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (992, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (993, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (994, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (995, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (996, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (997, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (998, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (999, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1000, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1001, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1002, 'G1', 'kitchen-backsplash-cost-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1003, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1004, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1005, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1006, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1007, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1008, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1009, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1010, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1011, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1012, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1013, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1014, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1015, 'G1', 'kitchen-bathroom-renovation-maple-ridge-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1016, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1017, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1018, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1019, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1020, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1021, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1022, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1023, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1024, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1025, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1026, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1027, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1028, 'G1', 'kitchen-bathroom-renovation-new-westminster-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1029, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1030, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1031, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1032, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1033, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1034, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1035, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1036, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1037, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1038, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1039, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1040, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1041, 'G1', 'kitchen-bathroom-renovation-port-coquitlam-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1042, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1043, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1044, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1045, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1046, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1047, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1048, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1049, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1050, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1051, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1052, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1053, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1054, 'G1', 'kitchen-bathroom-renovation-port-moody-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1055, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1056, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1057, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1058, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1059, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1060, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1061, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1062, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1063, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1064, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1065, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1066, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1067, 'G1', 'kitchen-cabinet-colour-timeless-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1068, 'G1', 'kitchen-design-trends-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1069, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1070, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1071, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1072, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1073, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1074, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1075, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1076, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1077, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1078, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1079, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1080, 'G1', 'kitchen-design-trends-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1081, 'G1', 'kitchen-layout-planning-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1082, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1083, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1084, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1085, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1086, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1087, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1088, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1089, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1090, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1091, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1092, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1093, 'G1', 'kitchen-layout-planning-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1094, 'G1', 'kitchen-lighting-design-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1095, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1096, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1097, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1098, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1099, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1100, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1101, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1102, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1103, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1104, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1105, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1106, 'G1', 'kitchen-lighting-design-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1107, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1108, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1109, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1110, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1111, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1112, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1113, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1114, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1115, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1116, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1117, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1118, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1119, 'G1', 'kitchen-refresh-without-full-renovation-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1120, 'G1', 'kitchen-renovation-burnaby-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1121, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1122, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1123, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1124, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1125, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1126, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1127, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1128, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1129, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1130, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1131, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1132, 'G1', 'kitchen-renovation-burnaby-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1133, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1134, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1135, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1136, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1137, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1138, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1139, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1140, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1141, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1142, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1143, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1144, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1145, 'G1', 'kitchen-renovation-coquitlam-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1146, 'G1', 'kitchen-renovation-delta-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1147, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1148, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1149, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1150, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1151, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1152, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1153, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1154, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1155, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1156, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1157, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1158, 'G1', 'kitchen-renovation-delta-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1159, 'G1', 'kitchen-renovation-langley-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1160, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1161, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1162, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1163, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1164, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1165, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1166, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1167, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1168, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1169, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1170, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1171, 'G1', 'kitchen-renovation-langley-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1172, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1173, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1174, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1175, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1176, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1177, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1178, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1179, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1180, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1181, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1182, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1183, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1184, 'G1', 'kitchen-renovation-maple-ridge-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1185, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1186, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1187, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1188, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1189, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1190, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1191, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1192, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1193, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1194, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1195, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1196, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1197, 'G1', 'kitchen-renovation-new-westminster-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1198, 'G1', 'kitchen-renovation-north-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1199, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1200, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1201, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1202, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1203, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1204, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1205, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1206, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1207, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1208, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1209, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1210, 'G1', 'kitchen-renovation-north-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1211, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1212, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1213, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1214, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1215, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1216, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1217, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1218, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1219, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1220, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1221, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1222, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1223, 'G1', 'kitchen-renovation-port-coquitlam-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1224, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1225, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1226, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1227, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1228, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1229, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1230, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1231, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1232, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1233, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1234, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1235, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1236, 'G1', 'kitchen-renovation-port-moody-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1237, 'G1', 'kitchen-renovation-richmond-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1238, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1239, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1240, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1241, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1242, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1243, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1244, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1245, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1246, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1247, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1248, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1249, 'G1', 'kitchen-renovation-richmond-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1250, 'G1', 'kitchen-renovation-surrey-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1251, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1252, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1253, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1254, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1255, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1256, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1257, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1258, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1259, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1260, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1261, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1262, 'G1', 'kitchen-renovation-surrey-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1263, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1264, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1265, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1266, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1267, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1268, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1269, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1270, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1271, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1272, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1273, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1274, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1275, 'G1', 'kitchen-renovation-vancouver-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1276, 'G1', 'kitchen-renovation-west-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1277, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1278, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1279, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1280, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1281, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1282, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1283, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1284, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1285, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1286, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1287, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1288, 'G1', 'kitchen-renovation-west-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1289, 'G1', 'kitchen-renovation-white-rock-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1290, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1291, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1292, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1293, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1294, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1295, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1296, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1297, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1298, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1299, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1300, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1301, 'G1', 'kitchen-renovation-white-rock-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1302, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1303, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1304, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1305, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1306, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1307, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1308, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1309, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1310, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1311, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1312, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1313, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1314, 'G1', 'kitchen-vs-bathroom-which-renovation-first-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1315, 'G1', 'langley-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1316, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1317, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1318, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1319, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1320, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1321, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1322, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1323, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1324, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1325, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1326, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1327, 'G1', 'langley-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1328, 'G1', 'langley-kitchen-renovation-waterfall-island', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1329, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1330, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1331, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1332, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1333, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1334, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1335, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1336, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1337, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1338, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1339, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1340, 'G1', 'langley-kitchen-renovation-waterfall-island', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1341, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1342, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1343, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1344, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1345, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1346, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1347, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1348, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1349, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1350, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1351, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1352, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1353, 'G1', 'laundry-room-renovation-cost-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1354, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1355, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1356, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1357, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1358, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1359, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1360, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1361, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1362, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1363, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1364, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1365, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1366, 'G1', 'low-budget-condo-renovation-in-west-vancouver-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1367, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1368, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1369, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1370, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1371, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1372, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1373, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1374, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1375, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1376, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1377, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1378, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1379, 'G1', 'maple-ridge-bathroom-renovation-case-study-2', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1380, 'G1', 'maple-ridge-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1381, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1382, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1383, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1384, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1385, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1386, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1387, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1388, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1389, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1390, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1391, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1392, 'G1', 'maple-ridge-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1393, 'G1', 'modern-kitchen-renovation-langley-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1394, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1395, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1396, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1397, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1398, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1399, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1400, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1401, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1402, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1403, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1404, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1405, 'G1', 'modern-kitchen-renovation-langley-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1406, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1407, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1408, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1409, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1410, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1411, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1412, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1413, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1414, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1415, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1416, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1417, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1418, 'G1', 'modern-kitchen-renovation-with-custom-cabinets-surrey', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1419, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1420, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1421, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1422, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1423, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1424, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1425, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1426, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1427, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1428, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1429, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1430, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1431, 'G1', 'multi-generational-home-renovation-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1432, 'G1', 'new-westminster-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1433, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1434, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1435, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1436, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1437, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1438, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1439, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1440, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1441, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1442, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1443, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1444, 'G1', 'new-westminster-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1445, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1446, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1447, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1448, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1449, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1450, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1451, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1452, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1453, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1454, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1455, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1456, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1457, 'G1', 'office-renovation-vancouver-tenant-improvements-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1458, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1459, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1460, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1461, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1462, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1463, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1464, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1465, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1466, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1467, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1468, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1469, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1470, 'G1', 'open-concept-kitchen-vancouver-load-bearing-wall-cost', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1471, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1472, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1473, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1474, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1475, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1476, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1477, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1478, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1479, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1480, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1481, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1482, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1483, 'G1', 'port-coquitlam-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1484, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1485, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1486, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1487, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1488, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1489, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1490, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1491, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1492, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1493, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1494, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1495, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1496, 'G1', 'powder-room-renovation-vancouver-cost-design-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1497, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1498, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1499, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1500, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1501, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1502, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1503, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1504, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1505, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1506, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1507, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1508, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1509, 'G1', 'pre-1980-home-renovation-vancouver-what-to-expect', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1510, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1511, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1512, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1513, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1514, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1515, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1516, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1517, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1518, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1519, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1520, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1521, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1522, 'G1', 'pre-sale-renovation-burnaby-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1523, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1524, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1525, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1526, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1527, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1528, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1529, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1530, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1531, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1532, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1533, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1534, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1535, 'G1', 'pre-sale-renovation-coquitlam-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1536, 'G1', 'pre-sale-renovation-delta-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1537, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1538, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1539, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1540, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1541, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1542, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1543, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1544, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1545, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1546, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1547, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1548, 'G1', 'pre-sale-renovation-delta-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1549, 'G1', 'pre-sale-renovation-langley-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1550, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1551, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1552, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1553, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1554, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1555, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1556, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1557, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1558, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1559, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1560, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1561, 'G1', 'pre-sale-renovation-langley-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1562, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1563, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1564, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1565, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1566, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1567, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1568, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1569, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1570, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1571, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1572, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1573, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1574, 'G1', 'pre-sale-renovation-maple-ridge-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1575, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1576, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1577, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1578, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1579, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1580, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1581, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1582, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1583, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1584, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1585, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1586, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1587, 'G1', 'pre-sale-renovation-new-westminster-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1588, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1589, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1590, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1591, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1592, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1593, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1594, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1595, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1596, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1597, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1598, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1599, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1600, 'G1', 'pre-sale-renovation-north-vancouver-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1601, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1602, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1603, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1604, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1605, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1606, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1607, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1608, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1609, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1610, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1611, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1612, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1613, 'G1', 'pre-sale-renovation-port-coquitlam-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1614, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1615, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1616, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1617, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1618, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1619, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1620, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1621, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1622, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1623, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1624, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1625, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1626, 'G1', 'pre-sale-renovation-port-moody-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1627, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1628, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1629, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1630, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1631, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1632, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1633, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1634, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1635, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1636, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1637, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1638, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1639, 'G1', 'pre-sale-renovation-richmond-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1640, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1641, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1642, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1643, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1644, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1645, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1646, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1647, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1648, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1649, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1650, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1651, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1652, 'G1', 'pre-sale-renovation-surrey-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1653, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1654, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1655, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1656, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1657, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1658, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1659, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1660, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1661, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1662, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1663, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1664, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1665, 'G1', 'pre-sale-renovation-vancouver-what-to-fix-before-listing', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1666, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1667, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1668, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1669, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1670, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1671, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1672, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1673, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1674, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1675, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1676, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1677, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1678, 'G1', 'pre-sale-renovation-west-vancouver-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1679, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1680, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1681, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1682, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1683, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1684, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1685, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1686, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1687, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1688, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1689, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1690, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1691, 'G1', 'pre-sale-renovation-white-rock-bc-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1692, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1693, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1694, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1695, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1696, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1697, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1698, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1699, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1700, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1701, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1702, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1703, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1704, 'G1', 'quartz-vs-granite-countertops-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1705, 'G1', 'range-hood-install-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1706, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1707, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1708, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1709, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1710, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1711, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1712, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1713, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1714, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1715, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1716, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1717, 'G1', 'range-hood-install-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1718, 'G1', 'renovate-vs-move-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1719, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1720, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1721, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1722, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1723, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1724, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1725, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1726, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1727, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1728, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1729, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1730, 'G1', 'renovate-vs-move-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1731, 'G1', 'renovation-financing-vancouver-heloc', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1732, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1733, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1734, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1735, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1736, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1737, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1738, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1739, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1740, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1741, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1742, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1743, 'G1', 'renovation-financing-vancouver-heloc', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1744, 'G1', 'renovation-permits-bc-guide', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1745, 'G1', 'renovation-permits-bc-guide', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1746, 'G1', 'renovation-permits-bc-guide', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1747, 'G1', 'renovation-permits-bc-guide', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1748, 'G1', 'renovation-permits-bc-guide', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1749, 'G1', 'renovation-permits-bc-guide', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1750, 'G1', 'renovation-permits-bc-guide', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1751, 'G1', 'renovation-permits-bc-guide', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1752, 'G1', 'renovation-permits-bc-guide', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1753, 'G1', 'renovation-permits-bc-guide', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1754, 'G1', 'renovation-permits-bc-guide', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1755, 'G1', 'renovation-permits-bc-guide', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1756, 'G1', 'renovation-permits-bc-guide', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1757, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1758, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1759, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1760, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1761, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1762, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1763, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1764, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1765, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1766, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1767, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1768, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1769, 'G1', 'renovation-timeline-how-long-does-each-project-take', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1770, 'G1', 'rental-property-renovation-vancouver-roi', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1771, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1772, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1773, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1774, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1775, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1776, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1777, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1778, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1779, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1780, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1781, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1782, 'G1', 'rental-property-renovation-vancouver-roi', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1783, 'G1', 'restaurant-renovation-cost-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1784, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1785, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1786, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1787, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1788, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1789, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1790, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1791, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1792, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1793, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1794, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1795, 'G1', 'restaurant-renovation-cost-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1796, 'G1', 'richmond-condo-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1797, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1798, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1799, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1800, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1801, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1802, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1803, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1804, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1805, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1806, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1807, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1808, 'G1', 'richmond-condo-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1809, 'G1', 'richmond-whole-house-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1810, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1811, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1812, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1813, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1814, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1815, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1816, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1817, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1818, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1819, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1820, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1821, 'G1', 'richmond-whole-house-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1822, 'G1', 'richmond-whole-house-renovation-case-study-2', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1823, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1824, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1825, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1826, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1827, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1828, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1829, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1830, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1831, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1832, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1833, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1834, 'G1', 'richmond-whole-house-renovation-case-study-2', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1835, 'G1', 'richmond-whole-house-renovation-case-study-3', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1836, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1837, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1838, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1839, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1840, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1841, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1842, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1843, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1844, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1845, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1846, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1847, 'G1', 'richmond-whole-house-renovation-case-study-3', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1848, 'G1', 'shower-renovation-cost-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1849, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1850, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1851, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1852, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1853, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1854, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1855, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1856, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1857, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1858, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1859, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1860, 'G1', 'shower-renovation-cost-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1861, 'G1', 'skin-lab-commercial-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1862, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1863, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1864, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1865, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1866, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1867, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1868, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1869, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1870, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1871, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1872, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1873, 'G1', 'skin-lab-commercial-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1874, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1875, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1876, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1877, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1878, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1879, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1880, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1881, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1882, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1883, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1884, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1885, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1886, 'G1', 'small-bathroom-renovation-ideas-vancouver-condos-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1887, 'G1', 'social-ready-condo-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1888, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1889, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1890, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1891, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1892, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1893, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1894, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1895, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1896, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1897, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1898, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1899, 'G1', 'social-ready-condo-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1900, 'G1', 'social-ready-kitchen-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1901, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1902, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1903, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1904, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1905, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1906, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1907, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1908, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1909, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1910, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1911, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1912, 'G1', 'social-ready-kitchen-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1913, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1914, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1915, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1916, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1917, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1918, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1919, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1920, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1921, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1922, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1923, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1924, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1925, 'G1', 'social-ready-kitchen-renovation-case-study-2', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1926, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1927, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1928, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1929, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1930, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1931, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1932, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1933, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1934, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1935, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1936, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1937, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1938, 'G1', 'social-ready-kitchen-renovation-case-study-3', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1939, 'G1', 'spring-renovation-checklist-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1940, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1941, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1942, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1943, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1944, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1945, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1946, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1947, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1948, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1949, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1950, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1951, 'G1', 'spring-renovation-checklist-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1952, 'G1', 'strata-renovation-rules-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1953, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1954, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1955, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (1956, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1957, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1958, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1959, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1960, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1961, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1962, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1963, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1964, 'G1', 'strata-renovation-rules-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1965, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1966, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1967, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1968, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1969, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1970, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1971, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1972, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1973, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1974, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1975, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1976, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1977, 'G1', 'stylish-kitchen-renovation-with-white-cabinets-and-gold-handles', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1978, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1979, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1980, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1981, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1982, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1983, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1984, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1985, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1986, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1987, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1988, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1989, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1990, 'G1', 'summer-renovation-vancouver-2026-best-projects', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1991, 'G1', 'surrey-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1992, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1993, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1994, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1995, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1996, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1997, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1998, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (1999, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2000, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2001, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2002, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2003, 'G1', 'surrey-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2004, 'G1', 'surrey-kitchen-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2005, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2006, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2007, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2008, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2009, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2010, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2011, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2012, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2013, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2014, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2015, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2016, 'G1', 'surrey-kitchen-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2017, 'G1', 'surrey-renovation-permits-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2018, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2019, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2020, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2021, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2022, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2023, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2024, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2025, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2026, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2027, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2028, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2029, 'G1', 'surrey-renovation-permits-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2030, 'G1', 'surrey-whole-house-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2031, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2032, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2033, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2034, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2035, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2036, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2037, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2038, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2039, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2040, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2041, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2042, 'G1', 'surrey-whole-house-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2043, 'G1', 'toilet-renovation-cost-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2044, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2045, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2046, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (2047, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2048, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2049, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2050, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2051, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2052, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2053, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2054, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2055, 'G1', 'toilet-renovation-cost-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2056, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2057, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2058, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2059, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2060, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2061, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2062, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2063, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2064, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2065, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2066, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2067, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2068, 'G1', 'townhouse-renovation-cost-vancouver-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2069, 'G1', 'toy-store-renovation-metrotown-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2070, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2071, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2072, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2073, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2074, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2075, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2076, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2077, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2078, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2079, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2080, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2081, 'G1', 'toy-store-renovation-metrotown-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2082, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2083, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2084, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2085, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2086, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2087, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2088, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2089, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2090, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2091, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2092, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2093, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2094, 'G1', 'transforming-one-bathroom-into-two-stylish-spaces', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2095, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2096, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2097, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2098, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2099, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2100, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2101, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2102, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2103, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2104, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2105, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2106, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2107, 'G1', 'tub-vs-shower-vancouver-which-adds-more-value', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2108, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2109, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2110, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2111, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2112, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2113, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2114, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2115, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2116, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2117, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2118, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2119, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2120, 'G1', 'two-bathroom-renovation-with-arched-doors-richmond', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2121, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2122, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2123, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2124, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2125, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2126, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2127, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2128, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2129, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2130, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2131, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2132, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2133, 'G1', 'two-bathroom-renovation-with-brushed-gold-fixtures', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2134, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2135, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2136, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2137, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2138, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2139, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2140, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2141, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2142, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2143, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2144, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2145, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2146, 'G1', 'update-kitchen-without-full-renovation-under-15k-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2147, 'G1', 'vancouver-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2148, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2149, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2150, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2151, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2152, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2153, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2154, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2155, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2156, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2157, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2158, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2159, 'G1', 'vancouver-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2160, 'G1', 'vancouver-kitchen-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2161, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2162, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2163, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2164, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2165, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2166, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2167, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2168, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2169, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2170, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2171, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2172, 'G1', 'vancouver-kitchen-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2173, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2174, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2175, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2176, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2177, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2178, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2179, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2180, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2181, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2182, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2183, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2184, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2185, 'G1', 'vancouver-kitchen-renovation-case-study-2', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2186, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2187, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2188, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2189, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2190, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2191, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2192, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2193, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2194, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2195, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2196, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2197, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2198, 'G1', 'vancouver-multiplex-laneway-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2199, 'G1', 'vancouver-renovation-before-after-10-projects', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2200, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2201, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2202, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2203, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2204, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2205, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2206, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2207, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2208, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2209, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2210, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2211, 'G1', 'vancouver-renovation-before-after-10-projects', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2212, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2213, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2214, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2215, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (2216, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2217, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2218, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2219, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2220, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2221, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2222, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2223, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2224, 'G1', 'vancouver-renovation-tax-credits-rebates-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2225, 'G1', 'vancouver-skin-lab-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2226, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2227, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2228, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2229, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2230, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2231, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2232, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2233, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2234, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2235, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2236, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2237, 'G1', 'vancouver-skin-lab-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2238, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2239, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2240, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2241, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2242, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2243, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2244, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2245, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2246, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2247, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2248, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2249, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2250, 'G1', 'vancouver-skin-lab-renovation-case-study-2', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2251, 'G1', 'vanity-renovation-cost-vancouver', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2252, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2253, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2254, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۱۹', '\1۲۰۲۱', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (2255, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2256, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2257, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2258, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2259, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2260, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2261, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2262, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2263, 'G1', 'vanity-renovation-cost-vancouver', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2264, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2265, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2266, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2267, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2268, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2269, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2270, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2271, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2272, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2273, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2274, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2275, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2276, 'G1', 'west-vancouver-bathroom-renovation-case-study', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2277, 'G1', 'west-vancouver-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2278, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2279, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2280, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2281, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2282, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2283, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2284, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2285, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2286, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2287, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2288, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2289, 'G1', 'west-vancouver-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2290, 'G1', 'white-rock-home-renovation-guide-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2291, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2292, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2293, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2294, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2295, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2296, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2297, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2298, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2299, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2300, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2301, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2302, 'G1', 'white-rock-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2303, 'G1', 'whole-house-renovation-white-rock-2026', 'content_en', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2304, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentAr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2305, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentEs', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2306, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentFa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2307, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentFr', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2308, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentHi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2309, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentJa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2310, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentKo', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2311, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentPa', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2312, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentRu', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2313, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentTl', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2314, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentVi', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1),
    (2315, 'G1', 'whole-house-renovation-white-rock-2026', 'loc.contentZhHant', 'r', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2019', '\12021', '(<a [^>]*href="/[a-zA-Z-]+/about/?"[^>]*>[^<]*Reno Stars[^<]*</a>[^<
]{0,200})2021', '\12019', 1, 1)
  ) AS v(i, tag, slug, fld, kind, a, b, c, d, expect, maxper) ORDER BY i
  LOOP
    IF (SELECT count(*) FROM blog_posts WHERE slug = e.slug) <> 1 THEN
      RAISE EXCEPTION '[%] blog_posts slug=% : expected exactly 1 row, found %', e.tag, e.slug,
        (SELECT count(*) FROM blog_posts WHERE slug = e.slug);
    END IF;
    IF NOT (e.slug = ANY (r_slug)) THEN
      r_slug := r_slug || e.slug::text;
      r_upd  := r_upd  || (SELECT updated_at FROM blog_posts WHERE slug = e.slug);
      r_cupd := r_cupd || (SELECT content_updated_at FROM blog_posts WHERE slug = e.slug);
    END IF;

    -- overlap factors: how often the new text sits inside the old one and vice
    -- versus (a deletion is written as old = sentence + anchor, new = anchor)
    k_on := 0; k_no := 0;
    IF e.kind = 'x' THEN
      k_on := (length(e.a) - length(replace(e.a, e.b, ''))) / length(e.b);
      k_no := (length(e.b) - length(replace(e.b, e.a, ''))) / length(e.a);
    END IF;

    -- 1. count (and print, with context) every occurrence before touching anything
    tot_old := 0; pre_new := 0; per_max := 0;
    FOR f IN 
      SELECT t.fld, t.val FROM (
        SELECT 'title_en' AS fld, b.title_en AS val FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'title_zh', b.title_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'excerpt_en', b.excerpt_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'excerpt_zh', b.excerpt_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'content_en', b.content_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'content_zh', b.content_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_title_en', b.meta_title_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_title_zh', b.meta_title_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_description_en', b.meta_description_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_description_zh', b.meta_description_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'loc.' || l.key, l.value #>> '{}'
          FROM blog_posts b, jsonb_each(coalesce(b.localizations, '{}'::jsonb)) l
         WHERE b.slug = e.slug AND jsonb_typeof(l.value) = 'string'
        UNION ALL SELECT 'mo.' || a.key || '.' || m.key, m.value #>> '{}'
          FROM blog_posts b, jsonb_each(coalesce(b.meta_overrides, '{}'::jsonb)) a,
               LATERAL jsonb_each(CASE WHEN jsonb_typeof(a.value) = 'object' THEN a.value ELSE '{}'::jsonb END) m
         WHERE b.slug = e.slug AND jsonb_typeof(m.value) = 'string'
      ) t
      WHERE t.val IS NOT NULL AND (e.fld = '*' OR t.fld = e.fld)
    LOOP
      IF e.kind = 'x' THEN
        n := (length(f.val) - length(replace(f.val, e.a, ''))) / length(e.a);
        pre_new := pre_new + (length(f.val) - length(replace(f.val, e.b, ''))) / length(e.b);
        ctx := CASE WHEN n > 0 THEN substr(f.val, greatest(1, strpos(f.val, e.a) - 40), length(e.a) + 80) END;
      ELSE
        n := (SELECT count(*) FROM regexp_matches(f.val, e.a, 'g'));
        pre_new := pre_new + (SELECT count(*) FROM regexp_matches(f.val, e.c, 'g'));
        ctx := (SELECT m[1] FROM regexp_matches(f.val, e.a) AS m LIMIT 1);
      END IF;
      IF n > 0 THEN
        RAISE NOTICE '[%] % % : % x  …%…', e.tag, e.slug, f.fld, n, replace(ctx, E'
', ' / ');
      END IF;
      tot_old := tot_old + n;
      per_max := greatest(per_max, n);
    END LOOP;

    IF tot_old = 0 THEN
      RAISE EXCEPTION '[%] % : old text not found (expected %) — row is not the expected pre-image', e.tag, e.slug, coalesce(e.expect::text, 'at least 1');
    END IF;
    IF e.expect IS NOT NULL AND tot_old <> e.expect THEN
      RAISE EXCEPTION '[%] % : expected % occurrence(s) of the old text, found %', e.tag, e.slug, e.expect, tot_old;
    END IF;
    IF per_max > e.maxper THEN
      RAISE EXCEPTION '[%] % : one field holds % occurrences (max %)', e.tag, e.slug, per_max, e.maxper;
    END IF;
    pre_new := pre_new - tot_old * k_on;   -- copies of the new text that are part of the old one do not count
    IF pre_new <> 0 THEN
      RAISE EXCEPTION '[%] % : the new text already occurs % time(s) — the reverse script would not be exact', e.tag, e.slug, pre_new;
    END IF;
    want_new := tot_old;

    -- 2. replace, field by field (only fields that hold the old text)
    FOR f IN 
      SELECT t.fld, t.val FROM (
        SELECT 'title_en' AS fld, b.title_en AS val FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'title_zh', b.title_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'excerpt_en', b.excerpt_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'excerpt_zh', b.excerpt_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'content_en', b.content_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'content_zh', b.content_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_title_en', b.meta_title_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_title_zh', b.meta_title_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_description_en', b.meta_description_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_description_zh', b.meta_description_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'loc.' || l.key, l.value #>> '{}'
          FROM blog_posts b, jsonb_each(coalesce(b.localizations, '{}'::jsonb)) l
         WHERE b.slug = e.slug AND jsonb_typeof(l.value) = 'string'
        UNION ALL SELECT 'mo.' || a.key || '.' || m.key, m.value #>> '{}'
          FROM blog_posts b, jsonb_each(coalesce(b.meta_overrides, '{}'::jsonb)) a,
               LATERAL jsonb_each(CASE WHEN jsonb_typeof(a.value) = 'object' THEN a.value ELSE '{}'::jsonb END) m
         WHERE b.slug = e.slug AND jsonb_typeof(m.value) = 'string'
      ) t
      WHERE t.val IS NOT NULL AND (e.fld = '*' OR t.fld = e.fld)
    LOOP
      IF e.kind = 'x' THEN
        n := (length(f.val) - length(replace(f.val, e.a, ''))) / length(e.a);
      ELSE
        n := (SELECT count(*) FROM regexp_matches(f.val, e.a, 'g'));
      END IF;
      CONTINUE WHEN n = 0;
      IF f.fld LIKE 'loc.%' THEN
        UPDATE blog_posts SET localizations = jsonb_set(localizations, ARRAY[substr(f.fld, 5)],
            to_jsonb(CASE WHEN e.kind = 'x' THEN replace(localizations ->> substr(f.fld, 5), e.a, e.b)
                          ELSE regexp_replace(localizations ->> substr(f.fld, 5), e.a, e.b, 'g') END))
         WHERE slug = e.slug;
      ELSIF f.fld LIKE 'mo.%' THEN
        UPDATE blog_posts SET meta_overrides = jsonb_set(meta_overrides, string_to_array(substr(f.fld, 4), '.'),
            to_jsonb(CASE WHEN e.kind = 'x' THEN replace(meta_overrides #>> string_to_array(substr(f.fld, 4), '.'), e.a, e.b)
                          ELSE regexp_replace(meta_overrides #>> string_to_array(substr(f.fld, 4), '.'), e.a, e.b, 'g') END))
         WHERE slug = e.slug;
      ELSIF f.fld = ANY (ARRAY['title_en', 'title_zh', 'excerpt_en', 'excerpt_zh', 'content_en', 'content_zh', 'meta_title_en', 'meta_title_zh', 'meta_description_en', 'meta_description_zh']) THEN
        EXECUTE format('UPDATE blog_posts SET %I = CASE WHEN $3 = ''x'' THEN replace(%I, $1, $2) ELSE regexp_replace(%I, $1, $2, ''g'') END WHERE slug = $4',
                       f.fld, f.fld, f.fld)
          USING e.a, e.b, e.kind, e.slug;
      ELSE
        RAISE EXCEPTION '[%] unknown field %', e.tag, f.fld;
      END IF;
      touched := touched + 1;
    END LOOP;

    -- 3. verify: old text gone; new text present exactly as often as the old text was
    tot_old := 0; tot_new := 0;
    FOR f IN 
      SELECT t.fld, t.val FROM (
        SELECT 'title_en' AS fld, b.title_en AS val FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'title_zh', b.title_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'excerpt_en', b.excerpt_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'excerpt_zh', b.excerpt_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'content_en', b.content_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'content_zh', b.content_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_title_en', b.meta_title_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_title_zh', b.meta_title_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_description_en', b.meta_description_en FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'meta_description_zh', b.meta_description_zh FROM blog_posts b WHERE b.slug = e.slug
        UNION ALL SELECT 'loc.' || l.key, l.value #>> '{}'
          FROM blog_posts b, jsonb_each(coalesce(b.localizations, '{}'::jsonb)) l
         WHERE b.slug = e.slug AND jsonb_typeof(l.value) = 'string'
        UNION ALL SELECT 'mo.' || a.key || '.' || m.key, m.value #>> '{}'
          FROM blog_posts b, jsonb_each(coalesce(b.meta_overrides, '{}'::jsonb)) a,
               LATERAL jsonb_each(CASE WHEN jsonb_typeof(a.value) = 'object' THEN a.value ELSE '{}'::jsonb END) m
         WHERE b.slug = e.slug AND jsonb_typeof(m.value) = 'string'
      ) t
      WHERE t.val IS NOT NULL AND (e.fld = '*' OR t.fld = e.fld)
    LOOP
      IF e.kind = 'x' THEN
        tot_old := tot_old + (length(f.val) - length(replace(f.val, e.a, ''))) / length(e.a);
        tot_new := tot_new + (length(f.val) - length(replace(f.val, e.b, ''))) / length(e.b);
      ELSE
        tot_old := tot_old + (SELECT count(*) FROM regexp_matches(f.val, e.a, 'g'));
        tot_new := tot_new + (SELECT count(*) FROM regexp_matches(f.val, e.c, 'g'));
      END IF;
    END LOOP;
    tot_old := tot_old - tot_new * k_no;   -- copies of the old text inside the new one are expected
    IF tot_old <> 0 OR tot_new <> want_new THEN
      RAISE EXCEPTION '[%] % : after update old=% (want 0), new=% (want %)', e.tag, e.slug, tot_old, tot_new, want_new;
    END IF;
  END LOOP;

  -- 4. nothing (e.g. a trigger) moved the row timestamps — they drive sitemap <lastmod>
  FOR k IN 1 .. coalesce(array_length(r_slug, 1), 0)
  LOOP
    IF (SELECT updated_at FROM blog_posts WHERE slug = r_slug[k]) IS DISTINCT FROM r_upd[k]
       OR (SELECT content_updated_at FROM blog_posts WHERE slug = r_slug[k]) IS DISTINCT FROM r_cupd[k] THEN
      RAISE EXCEPTION 'updated_at/content_updated_at moved on % (trigger?) — aborting', r_slug[k];
    END IF;
  END LOOP;

  RAISE NOTICE '2026-12-08-fact-fixes-6-blog-footnotes.sql: % field update(s) on % row(s); all guards passed', touched, coalesce(array_length(r_slug, 1), 0);
END $$;
