-- Site-wide fact corrections, batch 2 — DATA half, part 6b (review S1/S10, 2026-12-08).
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-6b-blog-footnotes-unpublished.sql --dry-run   # rolls back; prints every hit with context (NOTICE lines)
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-6b-blog-footnotes-unpublished.sql
-- Rollback: scripts/migrations/2026-12-08-fact-fixes-6b-blog-footnotes-unpublished-rollback.sql
-- ON PRODUCTION: --dry-run FIRST, ALWAYS (review N3). Run it with --dry-run, read the NOTICE
-- lines, and only then run it for real. The 144-field count is from the 2026-08-12 local
-- snapshot; Dev's 2026-12-07 CSV lists only 73 rows for these 12 posts, so production may
-- hold a different number of fields. Any mismatch makes a guard ABORT THE WHOLE FILE and
-- nothing is written. Do NOT loosen a guard to get past it: stop and report the NOTICE output.
--
-- G1 for the posts part 6 left out on purpose: the "About Reno Stars … since 2019"
-- footnote -> 2021 in the 12 blog posts Dev's table marks page_not_live /
-- live_without_phrase (the 5 live_without_phrase posts are 5 of the same 12, so
-- this is 12 posts, not 17). Their public URLs do not show the footnote today
-- (308 to a cost guide, or not live), but the rows still carry it and would show
-- it again if republished. English and every translation (13 languages; zh has
-- none), 144 fields from the 2026-08-12 snapshot, 3 of them in Persian digits.
-- Only the year inside the footnote sentence ([… Reno Stars …](/…/about/) … 2019) changes.
-- Not named "part 7": part 7 is reserved for the translated-sentence batch Ryan decides.
--
-- Rows are located by SLUG. Guards — any failure aborts the whole file:
--   * the slug exists exactly once;
--   * the footnote year occurs exactly once per listed field (count from the snapshot);
--   * the 2021 form does not already occur (so the rollback is an exact reverse);
--   * after the update the 2019 form is gone and the 2021 form occurs exactly as often;
--   * updated_at / content_updated_at are unchanged (trigger on blog_posts: NOT confirmed
--     on production — see scripts/checks/2026-12-08-fact-fixes-check-triggers.sql).
--
-- BEFORE running — archive the rows (deploy step, on production, by the deploy runner):
--   \copy (SELECT id, slug, content_en, localizations, updated_at, content_updated_at
--            FROM blog_posts WHERE slug IN ('north-vancouver-home-renovation-guide-2026', 'bathroom-renovation-cost-richmond-bc-2026', 'basement-renovation-cost-vancouver-2026', 'renovation-cost-vancouver-2026-complete-guide', 'delta-home-renovation-guide-2026', 'condo-renovation-north-vancouver-2026', 'bathroom-renovation-port-moody-2026', 'port-moody-home-renovation-guide-2026', 'basement-suite-renovation-cost-vancouver', 'average-bathroom-renovation-cost-vancouver', 'bathroom-renovation-cost-vancouver-by-style', 'bathroom-renovation-cost-vancouver-by-size'))
--     TO 'fact_fixes_6b_pre_2026-12-08.csv' CSV HEADER
-- AFTER running — refresh the cache per blog slug (existing revalidate flow).
--
-- db-query prints "0 row(s) changed" for a DO block (a DO block returns no row count);
-- what changed is in the NOTICE lines, which db-query echoes as "NOTICE …".
-- Same output without db-query: psql -v ON_ERROR_STOP=1, then  BEGIN; \i <this file>; ROLLBACK;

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
    (1, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (2, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (3, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (4, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (5, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (6, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (7, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (8, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (9, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (10, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (11, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (12, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (13, 'G1b', 'north-vancouver-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (14, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (15, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (16, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (17, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})۲۰۱۹', '\1۲۰۲۱', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (18, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (19, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (20, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (21, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (22, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (23, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (24, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (25, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (26, 'G1b', 'bathroom-renovation-cost-richmond-bc-2026', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (27, 'G1b', 'basement-renovation-cost-vancouver-2026', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (28, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (29, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (30, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (31, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (32, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (33, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (34, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (35, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (36, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (37, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (38, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (39, 'G1b', 'basement-renovation-cost-vancouver-2026', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (40, 'G1b', 'renovation-cost-vancouver-2026-complete-guide', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (41, 'G1b', 'delta-home-renovation-guide-2026', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (42, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (43, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (44, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (45, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (46, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (47, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (48, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (49, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (50, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (51, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (52, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (53, 'G1b', 'delta-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (54, 'G1b', 'condo-renovation-north-vancouver-2026', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (55, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (56, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (57, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (58, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (59, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (60, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (61, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (62, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (63, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (64, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (65, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (66, 'G1b', 'condo-renovation-north-vancouver-2026', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (67, 'G1b', 'bathroom-renovation-port-moody-2026', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (68, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (69, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (70, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (71, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (72, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (73, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (74, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (75, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (76, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (77, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (78, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (79, 'G1b', 'bathroom-renovation-port-moody-2026', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (80, 'G1b', 'port-moody-home-renovation-guide-2026', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (81, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (82, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (83, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (84, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (85, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (86, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (87, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (88, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (89, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (90, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (91, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (92, 'G1b', 'port-moody-home-renovation-guide-2026', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (93, 'G1b', 'basement-suite-renovation-cost-vancouver', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (94, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (95, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (96, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (97, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (98, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (99, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (100, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (101, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (102, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (103, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (104, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (105, 'G1b', 'basement-suite-renovation-cost-vancouver', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (106, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (107, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (108, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (109, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (110, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (111, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (112, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (113, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (114, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (115, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (116, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (117, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (118, 'G1b', 'average-bathroom-renovation-cost-vancouver', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (119, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (120, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (121, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (122, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})۲۰۱۹', '\1۲۰۲۱', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (123, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (124, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (125, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (126, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (127, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (128, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (129, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (130, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (131, 'G1b', 'bathroom-renovation-cost-vancouver-by-style', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (132, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'content_en', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (133, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentAr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (134, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentEs', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (135, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentFa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})۲۰۱۹', '\1۲۰۲۱', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})۲۰۲۱', '\1۲۰۱۹', 1, 1),
    (136, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentFr', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (137, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentHi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (138, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentJa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (139, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentKo', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (140, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentPa', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (141, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentRu', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (142, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentTl', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (143, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentVi', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1),
    (144, 'G1b', 'bathroom-renovation-cost-vancouver-by-size', 'loc.contentZhHant', 'r', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2019', '\12021', '(\[[^]\n]*Reno Stars[^]\n]*\]\(/[a-zA-Z-]+/about/?\)[^[\n]{0,200})2021', '\12019', 1, 1)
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

  RAISE NOTICE '2026-12-08-fact-fixes-6b-blog-footnotes-unpublished.sql: % field update(s) on % row(s); all guards passed', touched, coalesce(array_length(r_slug, 1), 0);
END $$;
