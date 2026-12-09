-- Site-wide fact corrections, batch 2 (request final_v4, 2026-12-08) — DATA half, part 3.
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-3-blog-counts.sql --dry-run   # rolls back; prints every hit with context (NOTICE lines)
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-3-blog-counts.sql
-- Rollback: scripts/migrations/2026-12-08-fact-fixes-3-blog-counts-rollback.sql
--
-- Blog rows NOT in the local snapshot — project counts (4.2 X1-X3 and company totals,
-- 4.2.1 N3-N27, 4.2.2 N29-N49, 4.3). Strings are the request file's own quotes (en / zh / zh-Hant).
--
-- v4 (2026-12-08, DI-78): X4 (delete the unsourced "survey of over 200 clients / 67%" sentence,
-- vancouver-renovation-contractor-questions-2026) is the LAST two edits of this file. It used to be
-- part 4, but it is anchored on the sentence N21 / N22 rewrite in this file, so on its own it can
-- never find its anchor (the 2026-12-08 production precheck failed it for exactly that reason).
-- In this file it is checked in the SAME transaction, AFTER N21/N22 are applied. The rollback
-- undoes X4 first, then N21/N22. There is no part 4 file any more.
-- X2 zh: production holds the sentence in traditional characters with a simplified 装
-- (聚星装修自2018年以來…完成超過200個浴室翻新項目。); the edit now quotes it exactly.
-- N23 (meta_description_en, varchar(155)): the v3 new text "from our completed Metro Vancouver
-- projects." made the whole value 156 characters and the 2026-12-09 production dry-run aborted
-- (value too long for type character varying(155)). Now "from 900+ Metro Vancouver projects."
-- — whole value 147 characters; keeps the 900+ figure N21 puts in the same post.
--
-- Rows are located by SLUG (no row ids: the PR author has no production access).
-- Guards — any failure aborts the whole file (db-query runs it as ONE transaction):
--   * the slug exists exactly once;
--   * the old text occurs at least once (the row is not in the local snapshot, so its count is unknown — read the dry-run NOTICEs);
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
--            FROM blog_posts WHERE slug IN ('kitchen-renovation-cost-guide-bc-2026', 'bathtub-or-shower-vancouver-2026', 'first-time-home-renovation-metro-vancouver-2026', 'vancouver-renovation-hidden-costs-2026', 'before-renovation-vancouver-checklist', 'how-to-hire-a-renovation-contractor-in-vancouver-2026', 'pitt-meadows-renovation-guide-2026', 'reno-stars-reviews-vancouver-2026', 'before-after-renovation-vancouver', 'new-house-vs-renovation-vancouver', 'renovation-contractor-vancouver-vs-metro-cities-2026', 'tub-vs-walk-in-shower-renovation-vancouver-2026', 'vancouver-renovation-contractor-questions-2026', 'master-bathroom-renovation-cost-richmond-2026', 'interior-exterior-painting-vancouver-2026', 'common-renovation-mistakes-metro-vancouver-2026', 'renovation-cost-per-square-foot-vancouver-2026', 'vancouver-renovation-cost-2026'))
--     TO 'fact_fixes_3_pre_2026-12-08.csv' CSV HEADER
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
    (1, 'X1', 'kitchen-renovation-cost-guide-bc-2026', '*', 'x', 'Reno Stars has completed over 200 kitchen renovations across Metro Vancouver since 2015.', 'Reno Stars has completed many kitchen renovations across Metro Vancouver since 2021.', NULL, NULL, NULL::int, 1),
    (2, 'X1', 'kitchen-renovation-cost-guide-bc-2026', '*', 'x', '自2015年以来，聚星装修已在温哥华地区完成了超过200个厨房装修项目。', '自2021年以来，聚星装修已在温哥华地区完成了多个厨房装修项目。', NULL, NULL, NULL::int, 1),
    (3, 'X1', 'kitchen-renovation-cost-guide-bc-2026', '*', 'x', '自2015年以來，聚星裝修已在大溫哥華地區完成了超過200個廚房裝修項目。', '自2021年以來，聚星裝修已在大溫哥華地區完成了多個廚房裝修項目。', NULL, NULL, NULL::int, 1),
    (4, 'X2', 'bathtub-or-shower-vancouver-2026', '*', 'x', 'Reno Stars has completed over 200 bathroom renovations across Metro Vancouver since 2018.', 'Reno Stars has completed many bathroom renovations across Metro Vancouver since 2021.', NULL, NULL, NULL::int, 1),
    (5, 'X2', 'bathtub-or-shower-vancouver-2026', '*', 'x', '聚星装修自2018年以來已在卑詩省大溫地區完成超過200個浴室翻新項目。', '聚星装修自2021年以來已在卑詩省大溫地區完成多個浴室翻新項目。', NULL, NULL, NULL::int, 1),
    (6, 'X2', 'bathtub-or-shower-vancouver-2026', '*', 'x', '聚星裝修自2018年以來已在卑詩省大溫地區完成超過200個浴室翻新項目。', '聚星裝修自2021年以來已在卑詩省大溫地區完成多個浴室翻新項目。', NULL, NULL, NULL::int, 1),
    (7, 'X3', 'first-time-home-renovation-metro-vancouver-2026', '*', 'x', 'Reno Stars has completed over 200 renovations across Metro Vancouver.', 'Reno Stars has completed 900+ renovations across Metro Vancouver.', NULL, NULL, NULL::int, 1),
    (8, 'X3', 'vancouver-renovation-hidden-costs-2026', '*', 'x', 'Reno Stars has completed over 200 residential renovation projects across Metro Vancouver.', 'Reno Stars has completed 900+ residential renovation projects across Metro Vancouver.', NULL, NULL, NULL::int, 1),
    (9, 'X3', 'kitchen-renovation-cost-guide-bc-2026', '*', 'x', 'Our team has completed over 200 renovation projects across BC', 'Our team has completed 900+ renovation projects across BC', NULL, NULL, NULL::int, 1),
    (10, 'X3', 'kitchen-renovation-cost-guide-bc-2026', '*', 'x', '我们已完成超过200个BC省装修项目', '我们已完成900多个BC省装修项目', NULL, NULL, NULL::int, 1),
    (11, 'C-checklist', 'before-renovation-vancouver-checklist', '*', 'x', 'we have completed over 100 renovation projects in the region since 2018.', 'we have completed 900+ renovation projects in the region since 2021.', NULL, NULL, NULL::int, 1),
    (12, 'C-checklist', 'before-renovation-vancouver-checklist', '*', 'x', '自 2018 年以来在大温地区已完成超过 100 个装修项目。', '自 2021 年以来在大温地区已完成超过 900 个装修项目。', NULL, NULL, NULL::int, 1),
    (13, 'C-checklist-intro', 'before-renovation-vancouver-checklist', '*', 'x', 'based on 100+ completed Greater Vancouver projects.', 'based on 900+ completed Greater Vancouver projects.', NULL, NULL, NULL::int, 1),
    (14, 'C-checklist-intro', 'before-renovation-vancouver-checklist', '*', 'x', '本清单基于我们在大温地区完成的 100 多个项目', '本清单基于我们在大温地区完成的 900 多个项目', NULL, NULL, NULL::int, 1),
    (15, 'C-hire', 'how-to-hire-a-renovation-contractor-in-vancouver-2026', '*', 'x', 'more than 100 renovation projects', '900+ renovation projects', NULL, NULL, NULL::int, 1),
    (16, 'C-pitt', 'pitt-meadows-renovation-guide-2026', '*', 'x', 'more than 100 renovation projects', '900+ renovation projects', NULL, NULL, NULL::int, 1),
    (17, 'C-reviews', 'reno-stars-reviews-vancouver-2026', '*', 'x', 'more than 100 renovation projects', '900+ renovation projects', NULL, NULL, NULL::int, 1),
    (18, 'N3', 'before-after-renovation-vancouver', '*', 'x', 'Here is what Reno Stars'' 2025–2026 project data shows across 58 completed renovations:', 'Here is what Reno Stars'' project data shows across its completed renovations:', NULL, NULL, NULL::int, 1),
    (19, 'N4', 'before-after-renovation-vancouver', '*', 'x', 'Reno Stars 2025-2026年的58個已完成工程數據顯示：', 'Reno Stars 已完成工程的數據顯示：', NULL, NULL, NULL::int, 1),
    (20, 'N5', 'before-after-renovation-vancouver', '*', 'x', '2025-2026年已完成58個工程，客戶滿意度評級為5星', '已完成多項工程，客戶滿意度評級為5星', NULL, NULL, NULL::int, 1),
    (21, 'N6', 'new-house-vs-renovation-vancouver', '*', 'x', 'Here is the honest financial comparison based on 58 real projects.', 'Here is the honest financial comparison based on our completed projects.', NULL, NULL, NULL::int, 1),
    (22, 'N7', 'new-house-vs-renovation-vancouver', '*', 'x', '以下是基于58个真实项目的诚实财务比较。', '以下是基于我们已完成项目的诚实财务比较。', NULL, NULL, NULL::int, 1),
    (23, 'N8', 'new-house-vs-renovation-vancouver', '*', 'x', 'based on what Reno Stars has seen across 58 completed Metro Vancouver projects in 2025–2026.', 'based on what Reno Stars has seen across its completed Metro Vancouver projects.', NULL, NULL, NULL::int, 1),
    (24, 'N9', 'new-house-vs-renovation-vancouver', '*', 'x', '以下是Reno Stars在2025-2026年完成58个大温哥华项目后得出的真实比较。', '以下是Reno Stars根据已完成的大温哥华项目得出的真实比较。', NULL, NULL, NULL::int, 1),
    (25, 'N10', 'new-house-vs-renovation-vancouver', '*', 'x', 'Based on 58 Metro Vancouver projects.', 'Based on our completed Metro Vancouver projects.', NULL, NULL, NULL::int, 1),
    (26, 'N11', 'new-house-vs-renovation-vancouver', '*', 'x', '基于58个大温哥华项目。', '基于我们已完成的大温哥华项目。', NULL, NULL, NULL::int, 1),
    (27, 'N12', 'new-house-vs-renovation-vancouver', '*', 'x', 'Reno Stars has completed 58 projects across Richmond, Vancouver, Burnaby, Coquitlam, North Vancouver, Port Moody, and Delta.', 'Reno Stars has completed 900+ projects across Richmond, Vancouver, Burnaby, Coquitlam, North Vancouver, Port Moody, and Delta.', NULL, NULL, NULL::int, 1),
    (28, 'N13', 'renovation-contractor-vancouver-vs-metro-cities-2026', '*', 'x', 'based on data from 58 completed Reno Stars projects across the region.', 'based on data from completed Reno Stars projects across the region.', NULL, NULL, NULL::int, 1),
    (29, 'N14', 'renovation-contractor-vancouver-vs-metro-cities-2026', '*', 'x', '根據聚星裝修在大溫地區完成的58個項目數據', '根據聚星裝修在大溫地區完成的項目數據', NULL, NULL, NULL::int, 1),
    (30, 'N15', 'renovation-contractor-vancouver-vs-metro-cities-2026', '*', 'x', 'We have completed 58 projects across the region and provide itemized written quotes', 'We have completed 900+ projects across the region and provide itemized written quotes', NULL, NULL, NULL::int, 1),
    (31, 'N16', 'renovation-contractor-vancouver-vs-metro-cities-2026', '*', 'x', '聚星裝修在大溫哥華各地完成了58個項目，', '聚星裝修在大溫哥華各地完成了900多個項目，', NULL, NULL, NULL::int, 1),
    (32, 'N17', 'renovation-contractor-vancouver-vs-metro-cities-2026', '*', 'x', 'Real data from 58 Metro Vancouver projects.', 'Real data from our completed Metro Vancouver projects.', NULL, NULL, NULL::int, 1),
    (33, 'N18', 'renovation-contractor-vancouver-vs-metro-cities-2026', '*', 'x', '來自58個大溫項目的真實數據。', '來自我們已完成的大溫項目的真實數據。', NULL, NULL, NULL::int, 1),
    (34, 'N19', 'tub-vs-walk-in-shower-renovation-vancouver-2026', '*', 'x', 'Reno Stars has completed over 58 renovation projects across Metro Vancouver.', 'Reno Stars has completed 900+ renovation projects across Metro Vancouver.', NULL, NULL, NULL::int, 1),
    (35, 'N20', 'tub-vs-walk-in-shower-renovation-vancouver-2026', '*', 'x', '聚星装修已在 Metro Vancouver 完成超过 58 个装修项目。', '聚星装修已在 Metro Vancouver 完成超过 900 个装修项目。', NULL, NULL, NULL::int, 1),
    (36, 'N21', 'vancouver-renovation-contractor-questions-2026', '*', 'x', 'Reno Stars has completed over 58 renovation projects across Vancouver, Richmond, Burnaby, Coquitlam, Surrey, and Delta', 'Reno Stars has completed 900+ renovation projects across Vancouver, Richmond, Burnaby, Coquitlam, Surrey, and Delta', NULL, NULL, NULL::int, 1),
    (37, 'N22', 'vancouver-renovation-contractor-questions-2026', '*', 'x', '聚星装修已完成超過58個項目，遍布溫哥華、列治文、本拿比、高貴林、素里及三角洲', '聚星装修已完成超過900個項目，遍布溫哥華、列治文、本拿比、高貴林、素里及三角洲', NULL, NULL, NULL::int, 1),
    (38, 'N23', 'vancouver-renovation-contractor-questions-2026', '*', 'x', 'Real costs, timelines, and red flags from 58+ Metro Vancouver projects.', 'Real costs, timelines, and red flags from 900+ Metro Vancouver projects.', NULL, NULL, NULL::int, 1),
    (39, 'N24', 'vancouver-renovation-contractor-questions-2026', '*', 'x', '來自大溫哥華58+個項目的真實費用、工期和危險信號。', '來自我們已完成的大溫哥華項目的真實費用、工期和危險信號。', NULL, NULL, NULL::int, 1),
    (40, 'N25', 'master-bathroom-renovation-cost-richmond-2026', '*', 'x', 'Reno Stars has completed 58 projects across Metro Vancouver including master bathroom renovations', 'Reno Stars has completed 900+ projects across Metro Vancouver including master bathroom renovations', NULL, NULL, NULL::int, 1),
    (41, 'N26', 'master-bathroom-renovation-cost-richmond-2026', '*', 'x', '聚星装修已在列治文、溫哥華及北溫完成 58 個項目，', '聚星装修已在列治文、溫哥華及北溫完成 900 多個項目，', NULL, NULL, NULL::int, 1),
    (42, 'N27', 'interior-exterior-painting-vancouver-2026', '*', 'x', 'Reno Stars has completed over 55 renovation projects across the Lower Mainland', 'Reno Stars has completed 900+ renovation projects across the Lower Mainland', NULL, NULL, NULL::int, 1),
    (43, 'N29', 'common-renovation-mistakes-metro-vancouver-2026', '*', 'x', 'Reno Stars has managed 58 projects across Metro Vancouver.', 'Reno Stars has managed 900+ projects across Metro Vancouver.', NULL, NULL, NULL::int, 1),
    (44, 'N30', 'common-renovation-mistakes-metro-vancouver-2026', '*', 'x', 'Reno Stars已完成大溫哥華58個裝修項目。', 'Reno Stars已完成大溫哥華900多個裝修項目。', NULL, NULL, NULL::int, 1),
    (45, 'N32', 'common-renovation-mistakes-metro-vancouver-2026', '*', 'x', 'Reno Stars has managed over 58 renovation projects across Richmond, Vancouver, Burnaby, Coquitlam, Port Moody, and North Vancouver.', 'Reno Stars has managed 900+ renovation projects across Richmond, Vancouver, Burnaby, Coquitlam, Port Moody, and North Vancouver.', NULL, NULL, NULL::int, 1),
    (46, 'N33', 'common-renovation-mistakes-metro-vancouver-2026', '*', 'x', '完成超過58個裝修項目。', '完成超過900個裝修項目。', NULL, NULL, NULL::int, 1),
    (47, 'N34', 'common-renovation-mistakes-metro-vancouver-2026', '*', 'x', 'Reno Stars is a registered residential builder with 58 completed projects across Metro Vancouver', 'Reno Stars is a registered residential builder with 900+ completed projects across Metro Vancouver', NULL, NULL, NULL::int, 1),
    (48, 'N35', 'common-renovation-mistakes-metro-vancouver-2026', '*', 'x', 'Reno Stars is a registered residential builder with 58 completed projects in Metro Vancouver', 'Reno Stars is a registered residential builder with 900+ completed projects in Metro Vancouver', NULL, NULL, NULL::int, 1),
    (49, 'N36', 'common-renovation-mistakes-metro-vancouver-2026', '*', 'x', '在大溫哥華擁有58個已完成項目，', '在大溫哥華擁有900多個已完成項目，', NULL, NULL, NULL::int, 1),
    (50, 'N37-40', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', 'Renovation Cost Per Square Foot Vancouver 2026: Real Data From 58 Projects', 'Renovation Cost Per Square Foot in Vancouver (2026 Data)', NULL, NULL, NULL::int, 3),
    (51, 'N41-42', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', '溫哥華2026年裝修每平方英尺費用：58個真實項目數據', '溫哥華裝修每平方英尺費用（2026 數據）', NULL, NULL, NULL::int, 3),
    (52, 'N43-47', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', 'Reno Stars analyzed 58 real Metro Vancouver projects to give you 2026 cost ranges', 'Reno Stars analyzed its completed Metro Vancouver projects to give you 2026 cost ranges', NULL, NULL, NULL::int, 1),
    (53, 'N44', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', 'Reno Stars分析了58個真實的溫哥華都會區項目，', 'Reno Stars分析了已完成的溫哥華都會區項目，', NULL, NULL, NULL::int, 1),
    (54, 'N45', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', 'Vancouver renovation cost per sqft: data from 58 real projects.', 'Vancouver renovation cost per sqft: data from our completed projects.', NULL, NULL, NULL::int, 1),
    (55, 'N46', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', '來自58個已完成項目的真實數據。', '來自我們已完成項目的真實數據。', NULL, NULL, NULL::int, 1),
    (56, 'N48', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', 'they come from 58 completed Reno Stars projects across Vancouver, Richmond, Burnaby, Delta, and Coquitlam.', 'they come from completed Reno Stars projects across Vancouver, Richmond, Burnaby, Delta, and Coquitlam.', NULL, NULL, NULL::int, 1),
    (57, 'N49', 'renovation-cost-per-square-foot-vancouver-2026', '*', 'x', '三角洲及高貴林完成的58個實際項目。', '三角洲及高貴林完成的實際項目。', NULL, NULL, NULL::int, 1),
    (58, 'P-h1', 'vancouver-renovation-cost-2026', '*', 'x', 'Vancouver Renovation Cost in 2026: Real Prices From 100+ Completed Projects', 'Vancouver Renovation Cost in 2026: Real Prices From Completed Projects', NULL, NULL, NULL::int, 3),
    (59, 'P-meta', 'vancouver-renovation-cost-2026', '*', 'x', 'Real pricing from 100+ completed Reno Stars projects.', 'Real pricing from completed Reno Stars projects.', NULL, NULL, NULL::int, 1),
    (60, 'P-excerpt', 'vancouver-renovation-cost-2026', '*', 'x', 'real pricing from 100+ completed projects.', 'real pricing from completed projects.', NULL, NULL, NULL::int, 1),
    (61, 'P-body', 'vancouver-renovation-cost-2026', '*', 'x', 'We have completed more than 100 renovation projects across Metro Vancouver, and we publish', 'We have completed many renovation projects across Metro Vancouver, and we publish', NULL, NULL, NULL::int, 1),
    (62, 'P-h1-zh', 'vancouver-renovation-cost-2026', '*', 'x', '2026年温哥华装修费用：100+真实项目报价', '2026年温哥华装修费用：真实项目报价', NULL, NULL, NULL::int, 3),
    (63, 'P-meta-zh', 'vancouver-renovation-cost-2026', '*', 'x', '大温哥华地区聚星装修100+真实项目报价。', '大温哥华地区聚星装修真实项目报价。', NULL, NULL, NULL::int, 1),
    (64, 'P-body-zh', 'vancouver-renovation-cost-2026', '*', 'x', '年100多个真实项目数据的支持。', '年真实项目数据的支持。', NULL, NULL, NULL::int, 1),
    (65, 'P-body-zh', 'vancouver-renovation-cost-2026', '*', 'x', '我们在大温哥华地区完成了100多个装修项目，', '我们在大温哥华地区完成了多个装修项目，', NULL, NULL, NULL::int, 1),
    (66, 'X4', 'vancouver-renovation-contractor-questions-2026', '*', 'x', 'A 2026 Reno Stars survey of over 200 Metro Vancouver renovation clients found that 67% of budget overruns stemmed from assumptions clients never verified before signing a contract. Reno Stars has completed 900+ renovation projects', 'Reno Stars has completed 900+ renovation projects', NULL, NULL, NULL::int, 1),
    (67, 'X4', 'vancouver-renovation-contractor-questions-2026', '*', 'x', '2026年聚星装修對大溫哥華200多位裝修客戶的調查顯示，67%的預算超支來自簽約前從未驗證的假設。聚星装修已完成超過900個項目', '聚星装修已完成超過900個項目', NULL, NULL, NULL::int, 1)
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

  RAISE NOTICE '2026-12-08-fact-fixes-3-blog-counts.sql: % field update(s) on % row(s); all guards passed', touched, coalesce(array_length(r_slug, 1), 0);
END $$;
