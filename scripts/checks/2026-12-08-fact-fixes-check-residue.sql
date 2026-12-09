-- READ-ONLY CHECK — fact corrections batch 2 (PR #421), review S9/S10: residue scan.
-- Run on production ONLY after Ryan approves, by whoever holds production access —
-- once BEFORE the parts 1–6b dry-runs (to see every place an old claim lives) and once
-- AFTER they are applied (what is left goes to Ryan: part 7 / further fixes):
--   psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f scripts/checks/2026-12-08-fact-fixes-check-residue.sql
-- RUN IT WITH `psql -f` ONLY — NOT `pnpm db:query` (review N2): the trailing ROLLBACK in
-- this file ends the transaction db:query opened, yet db:query still prints "APPLIED".
-- (The nested BEGIN READ ONLY itself still holds there.) ($DATABASE_URL = the target database's
-- connection string, supplied by whoever runs it; never paste a real one into this file.)
-- Nothing here writes: SELECTs only (dynamic SELECTs via query_to_xml), inside a READ ONLY
-- transaction that is rolled back. Kept in scripts/checks/, never in scripts/migrations/.
--
-- Output: one row per (table, column, kind) with hits > 0 — the count and up to ~400 chars
-- of row keys (slug where the table has one, else id). Only counts and keys, no text.
-- Matching is case-INSENSITIVE (~*, review N1): sentence-initial "Since 2019", "Over 100
-- projects", "Founded in 2020" and all-caps "OVER 100 PROJECTS" are reported too.
-- Numbers preceded by a digit, comma, dot or $ are skipped ("1,200+ CFM", "$100+"). Expect
-- some noise still: "100+ years" lifespans, building-era years ("2000–2020 年代"), review counts and
-- the §8 category counts (100+ strata, 100+ condo bathrooms, 25+ Burnaby …) also match.
-- Read the rows, not the totals.
--
-- Tables SCANNED (every text / varchar / json / jsonb column):
--   blog_posts, service_areas, services, service_benefits   (already scanned locally on the snapshot)
--   faqs (rendered on TEST A pages — check these rows first), projects, project_sites,
--   project_scopes, project_image_pairs, site_image_pairs, project_external_products,
--   site_external_products, designs, company_info, trust_badges, partners, property_types,
--   service_tags, testimonials, project_reviews (owner_response is ours; body is the
--   customer's words), social_media_posts, social_links
-- Tables deliberately NOT scanned:
--   app_secrets, admin_credentials   credentials — never read them in a content scan
--   contact_submissions              inbound customer messages (PII), not our copy
--   batch_upload_jobs                internal job log
--   google_reviews_cache             Google's copy of third-party reviews; we cannot edit it
-- A table added after this file was written is not scanned until it is added to the list.

BEGIN READ ONLY;

WITH kinds (kind, re) AS (VALUES
  -- company-total project counts, incl. Persian / Arabic-Indic digits and Chinese spacing
  ('project_count',
   '(?<![0-9,.$])(700|۷۰۰|٧٠٠) ?(\+|多|以上|件|개|से|ਤੋਂ)|(over|more than) (100|200|55|58) |(?<![0-9,.$])(100|200)\+ |(?<![0-9,.$])(100|200) ?(多|以上)|(?<![0-9,.$])58\+? ?(projects|个|個|項目|项目)|(بیش از|أكثر من) ?(۱۰۰|١٠٠|100|۲۰۰|٢٠٠|200|۷۰۰|٧٠٠|700) '),
  -- founding / "since" years (2005 2015 2017 2018 2019 2020), incl. translations + digit forms
  ('since_or_founded_year',
   '(since|desde|depuis|từ năm|kể từ năm|mula noong|с|منذ عام|از سال) ?(2005|2015|2017|2018|2019|2020|۲۰۱۹|۲۰۲۰|٢٠١٩|٢٠٢٠)|(2005|2015|2017|2018|2019|2020|۲۰۱۹|۲۰۲۰|٢٠١٩|٢٠٢٠) ?(年|년|से|ਤੋਂ)|(founded|established|成立[于於]?|創立|创立) ?(in )?(2005|2015|2017|2018|2019|2020)'),
  -- the unsourced survey sentence (X4)
  ('survey_67pct', '67 ?(%|٪)|(survey|調查|调查|調査|설문|encuesta|enquête|опрос).{0,80}(200|۲۰۰)')
),
cols AS (
  SELECT c.table_name, c.column_name,
         EXISTS (SELECT 1 FROM information_schema.columns s
                  WHERE s.table_schema = 'public' AND s.table_name = c.table_name AND s.column_name = 'slug') AS has_slug
    FROM information_schema.columns c
   WHERE c.table_schema = 'public'
     AND c.data_type IN ('text', 'character varying', 'json', 'jsonb')
     AND c.table_name IN ('blog_posts', 'service_areas', 'services', 'service_benefits',
                          'faqs', 'projects', 'project_sites', 'project_scopes', 'project_image_pairs',
                          'site_image_pairs', 'project_external_products', 'site_external_products',
                          'designs', 'company_info', 'trust_badges', 'partners', 'property_types',
                          'service_tags', 'testimonials', 'project_reviews', 'social_media_posts',
                          'social_links')
),
scan AS (
  SELECT cols.table_name, cols.column_name, kinds.kind,
         query_to_xml(format(
           'SELECT count(*) AS hits, left(string_agg(%1$s::text, %2$L ORDER BY %1$s::text), 400) AS sample
              FROM public.%3$I WHERE %4$I::text ~* %5$L',
           CASE WHEN cols.has_slug THEN 'slug' ELSE 'id' END, ', ',
           cols.table_name, cols.column_name, kinds.re), false, true, '') AS x
    FROM cols CROSS JOIN kinds
)
SELECT table_name, column_name, kind,
       (xpath('/row/hits/text()', x))[1]::text::int AS hits,
       (xpath('/row/sample/text()', x))[1]::text    AS row_keys
  FROM scan
 WHERE (xpath('/row/hits/text()', x))[1]::text::int > 0
 ORDER BY (table_name = 'faqs') DESC, table_name, kind, column_name;

ROLLBACK;
