-- Site-wide fact corrections, batch 2 (request final_v4, 2026-12-08) — DATA half, part 5.
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-5-blog-years.sql --dry-run   # rolls back; prints every hit with context (NOTICE lines)
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-5-blog-years.sql
-- Rollback: scripts/migrations/2026-12-08-fact-fixes-5-blog-years-rollback.sql
-- v4 (2026-12-08, DI-78): G7 zh (#26, richmond-whole-house-renovation-cost-2026) also matches the
-- spaced form "自 2017 年" that production holds ("自 ?" / " ?年").
--
-- Blog rows NOT in the local snapshot — founding-year sentences G2-G7 (-> 2021).
--
-- Rows are located by SLUG (no row ids: the PR author has no production access).
-- Guards — any failure aborts the whole file (db-query runs it as ONE transaction):
--   * the slug exists exactly once;
--   * the old text occurs at least once;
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
--            FROM blog_posts WHERE slug IN ('cabinet-refinish-vs-replace-vancouver-2026', 'walk-in-shower-conversion-vancouver-2026', 'poly-b-pipe-replacement-vancouver', 'kitchen-renovation-cost-richmond-bc-2026', 'before-after-renovation-vancouver', 'basement-suite-renovation-cost-coquitlam-2026', 'basement-renovation-vancouver-2026-costs-permits', 'kitchen-renovation-timeline-langley-bc-2026', 'landscaping-renovation-vancouver-2026-costs-guide', 'patio-renovation-vancouver-2026-costs-permits', 'roof-replacement-vancouver-2026-costs-guide', 'how-to-choose-renovation-contractor-vancouver-metro-2026', 'choose-renovation-contractor-vancouver-2026', 'should-i-renovate-before-selling-my-home-vancouver-2026', 'richmond-whole-house-renovation-cost-2026'))
--     TO 'fact_fixes_5_pre_2026-12-08.csv' CSV HEADER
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
    (1, 'G2', 'cabinet-refinish-vs-replace-vancouver-2026', '*', 'x', 'serving Metro Vancouver since 2020', 'serving Metro Vancouver since 2021', NULL, NULL, NULL::int, 1),
    (2, 'G2', 'cabinet-refinish-vs-replace-vancouver-2026', '*', 'x', '自2020年起服务大温哥华地区', '自2021年起服务大温哥华地区', NULL, NULL, NULL::int, 1),
    (3, 'G2', 'walk-in-shower-conversion-vancouver-2026', '*', 'x', 'serving Metro Vancouver since 2020', 'serving Metro Vancouver since 2021', NULL, NULL, NULL::int, 1),
    (4, 'G2', 'walk-in-shower-conversion-vancouver-2026', '*', 'x', '自2020年起服务大温哥华地区', '自2021年起服务大温哥华地区', NULL, NULL, NULL::int, 1),
    (5, 'G3', 'poly-b-pipe-replacement-vancouver', '*', 'r', '(replacing Poly-B[^.\n]{0,160}since )2020()', '\12021\2', '(replacing Poly-B[^.\n]{0,160}since )2021()', '\12020\2', NULL::int, 1),
    (6, 'G4', 'kitchen-renovation-cost-richmond-bc-2026', '*', 'x', 'kitchen projects in Richmond since 2020', 'kitchen projects in Richmond since 2021', NULL, NULL, NULL::int, 2),
    (7, 'G6', 'before-after-renovation-vancouver', '*', 'x', 'Reno Stars成立於2020年', 'Reno Stars成立於2021年', NULL, NULL, NULL::int, 1),
    (8, 'G7', 'basement-suite-renovation-cost-coquitlam-2026', '*', 'x', 'Reno Stars has been finishing Coquitlam basements since 2015.', 'Reno Stars has been finishing Coquitlam basements since 2021.', NULL, NULL, NULL::int, 1),
    (9, 'G7', 'basement-suite-renovation-cost-coquitlam-2026', '*', 'x', '聚星装修自2015年起承接高贵林地下室工程。', '聚星装修自2021年起承接高贵林地下室工程。', NULL, NULL, NULL::int, 1),
    (10, 'G7', 'basement-renovation-vancouver-2026-costs-permits', '*', 'r', '(completing basement renovations[^.\n]{0,160}since )2015()', '\12021\2', '(completing basement renovations[^.\n]{0,160}since )2021()', '\12015\2', NULL::int, 1),
    (11, 'G7', 'basement-renovation-vancouver-2026-costs-permits', '*', 'r', '(聚星装修自)2015(年以来一直在[^。\n]{0,80}完成地下室装修工程)', '\12021\2', '(聚星装修自)2021(年以来一直在[^。\n]{0,80}完成地下室装修工程)', '\12015\2', NULL::int, 1),
    (12, 'G7', 'kitchen-renovation-timeline-langley-bc-2026', '*', 'x', 'managed kitchen renovations across the entire Langley area since 2015', 'managed kitchen renovations across the entire Langley area since 2021', NULL, NULL, NULL::int, 1),
    (13, 'G7', 'kitchen-renovation-timeline-langley-bc-2026', '*', 'x', '聚星装修自2015年以来一直在整个兰里地区承接厨房装修工程', '聚星装修自2021年以来一直在整个兰里地区承接厨房装修工程', NULL, NULL, NULL::int, 1),
    (14, 'G7', 'landscaping-renovation-vancouver-2026-costs-guide', '*', 'r', '(completing landscaping projects[^.\n]{0,160}since )2015()', '\12021\2', '(completing landscaping projects[^.\n]{0,160}since )2021()', '\12015\2', NULL::int, 1),
    (15, 'G7', 'landscaping-renovation-vancouver-2026-costs-guide', '*', 'r', '(聚星装修自)2015(年以来[^。\n]{0,80}完成景观项目)', '\12021\2', '(聚星装修自)2021(年以来[^。\n]{0,80}完成景观项目)', '\12015\2', NULL::int, 1),
    (16, 'G7', 'patio-renovation-vancouver-2026-costs-permits', '*', 'r', '(聚星装修自)2015(年以来[^。\n]{0,80}安装和翻新户外休闲空间)', '\12021\2', '(聚星装修自)2021(年以来[^。\n]{0,80}安装和翻新户外休闲空间)', '\12015\2', NULL::int, 1),
    (17, 'G7', 'roof-replacement-vancouver-2026-costs-guide', '*', 'r', '(聚星装修自)2015(年以来[^。\n]{0,80}完成屋顶更换和全屋装修项目)', '\12021\2', '(聚星装修自)2021(年以来[^。\n]{0,80}完成屋顶更换和全屋装修项目)', '\12015\2', NULL::int, 1),
    (18, 'G7', 'how-to-choose-renovation-contractor-vancouver-metro-2026', '*', 'r', '(Reno Stars[^.\n]{0,160}since )2015()', '\12021\2', '(Reno Stars[^.\n]{0,160}since )2021()', '\12015\2', NULL::int, 1),
    (19, 'G7', 'how-to-choose-renovation-contractor-vancouver-metro-2026', '*', 'r', '(Reno Stars 自 )2015( 年以来一直在[^。\n]{0,80}承做住宅装修)', '\12021\2', '(Reno Stars 自 )2021( 年以来一直在[^。\n]{0,80}承做住宅装修)', '\12015\2', NULL::int, 1),
    (20, 'G7', 'choose-renovation-contractor-vancouver-2026', '*', 'x', 'every other Metro Vancouver city since 2005.', 'every other Metro Vancouver city since 2021.', NULL, NULL, NULL::int, 1),
    (21, 'G7', 'choose-renovation-contractor-vancouver-2026', '*', 'x', 'Reno Stars 自2005年起在大温地区', 'Reno Stars 自2021年起在大温地区', NULL, NULL, NULL::int, 1),
    (22, 'G7', 'should-i-renovate-before-selling-my-home-vancouver-2026', '*', 'x', 'Reno Stars has managed pre-sale projects in coastal environments since 2018', 'Reno Stars has managed pre-sale projects in coastal environments since 2021', NULL, NULL, NULL::int, 1),
    (23, 'G7', 'richmond-whole-house-renovation-cost-2026', '*', 'r', '(over 70 whole-house renovation projects[^.\n]{0,160}since )2017()', '\12021\2', '(over 70 whole-house renovation projects[^.\n]{0,160}since )2021()', '\12017\2', NULL::int, 1),
    (24, 'G3', 'poly-b-pipe-replacement-vancouver', '*', 'r', '((?:聚星装修|聚星裝修|Reno Stars)[^。
]{0,30}自)2020(年起)', '\12021\2', '((?:聚星装修|聚星裝修|Reno Stars)[^。
]{0,30}自)2021(年起)', '\12020\2', NULL::int, 1),
    (25, 'G4', 'kitchen-renovation-cost-richmond-bc-2026', '*', 'r', '((?:聚星装修|聚星裝修|Reno Stars)[^。
]{0,30}自)2020(年)', '\12021\2', '((?:聚星装修|聚星裝修|Reno Stars)[^。
]{0,30}自)2021(年)', '\12020\2', NULL::int, 2),
    (26, 'G7', 'richmond-whole-house-renovation-cost-2026', '*', 'r', '((?:聚星装修|聚星裝修|Reno Stars)[^。
]{0,30}自 ?)2017( ?年)', '\12021\2', '((?:聚星装修|聚星裝修|Reno Stars)[^。
]{0,30}自 ?)2021( ?年)', '\12017\2', NULL::int, 1)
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

  RAISE NOTICE '2026-12-08-fact-fixes-5-blog-years.sql: % field update(s) on % row(s); all guards passed', touched, coalesce(array_length(r_slug, 1), 0);
END $$;
