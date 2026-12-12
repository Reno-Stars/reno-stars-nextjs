-- =============================================================================
-- B-class facts + award badges — database pack (Captain 2026-12-12)
-- PR: feat/site-bclass-facts-2026-12-12. WRITTEN, NOT RUN: nobody has connected
-- to any database while preparing it. Captain reviews the dry-run output first.
--
-- Run with psql against the PRODUCTION website database (on the production Mac
-- — Ryan/Captain only; this PR never touches it):
--
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f scripts/sql/bclass_facts_2026_12_12.sql
--        -> read-only: prints the dry-run (section 2) and changes nothing.
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -v apply=1 -f scripts/sql/bclass_facts_2026_12_12.sql
--        -> one transaction: backup tables (1), dry-run (2), guarded UPDATEs
--           and post-checks (3), COMMIT. Any failed guard raises and the whole
--           transaction rolls back — backups included.
--   Rollback after a commit: scripts/sql/bclass_facts_2026_12_12_rollback.sql (4).
--
-- Column names come from lib/db/schema.ts only:
--   trust_badges(id, badge_en, badge_zh, display_order, is_active, localizations)
--   services(id, slug, description_en/zh, long_description_en/zh, localizations jsonb, dynamic_blocks jsonb)
--   service_areas(id, slug, description_en/zh, content_en/zh, highlights_en/zh,
--                 meta_title_en/zh, meta_description_en/zh, localizations jsonb)
--   faqs(id, service_area_id, question_en/zh, answer_en/zh, localizations jsonb)
--   service_benefits(id, service_id, benefit_en/zh, localizations jsonb)
-- Fragments were taken from the live public pages (curl, read-only) in their
-- RAW stored form (markdown included) and each was checked to occur on its own page.
--
-- SEO TEST A (14 /en/ service×city pages, byte-identical until 2027-02-04):
-- a TEST A page serializes its own city's service_areas row and its own
-- service's long description (markdown) into the HTML. Every fragment below was
-- checked against the raw HTML of all 14 TEST A pages: none of the text this
-- pack changes is on those pages. Text that IS on them is EXCLUDED (deferred
-- list at the end of this header) and must wait for the test read-out.
-- updated_at is deliberately left alone (no sitemap <lastmod> movement).
--
-- Trust badges: DEACTIVATED (is_active = false), not deleted. The site reads
-- only active badges (lib/db/queries/content.ts getTrustBadgesFromDb), so the
-- effect is identical; the rows stay as an audit trail, the unique badge_en
-- keeps the seed from re-inserting them, and undo is one UPDATE (or a click in
-- /admin/trust-badges).
--
-- Other locales: fragments cover EN, zh and zh-Hant (zh-Hant lives in
-- localizations). The dry-run's residue report (2c) lists every remaining
-- keyword hit, including the 11 other locales' localizations, for manual review.
--
-- After COMMIT: the pages are ISR-cached. Revalidate the changed paths
-- (POST /api/revalidate with REVALIDATE_SECRET, or re-save the rows in /admin)
-- for /<locale>/areas/<slug>/, /<locale>/services/<slug>/, /<locale>/ and
-- /<locale>/about/ — but NEVER a TEST A path.
--
-- DEFERRED (on a TEST A page — not in this pack):
--   service_areas   burnaby                        All Reno Stars projects come with a 3-year workmanship warranty. (+ zh/zh-Hant)  [basement_burnaby]
--   service_areas   burnaby|coquitlam|delta|langley|north-vancouver|port-coquitlam|white-rock highlights: **3-year workmanship warranty** on all renovation work  [own-city TEST A page serializes highlights]
--   service_areas   coquitlam                      backed by $5M CGL insurance, active WCB coverage, and a 3-year workmanship warranty. (+ zh highlight 所有工艺 3 年保  [kitchen_coquitlam]
--   services        bathroom|cabinet|kitchen       What's Always Included bullet: 3-year workmanship warranty (+ zh 3年工艺保修)  [own-service TEST A pages serialize long_description]
--   service_areas   burnaby                        $5M CGL insurance, active WCB coverage, 3-year workmanship warranty, and free quotes within 24 hours.  [basement_burnaby]
--   service_areas   burnaby                        All projects include permits, $5M CGL coverage, and a 3-year workmanship warranty.  [basement_burnaby]
--   service_areas   coquitlam                      All Coquitlam projects include permits, $5M CGL coverage, and a 3-year workmanship warranty.  [kitchen_coquitlam]
--   service_areas   coquitlam                      Free Coquitlam home renovation quotes available within 48 hours of site visit.  [kitchen_coquitlam]
--   service_areas   delta                          $5M CGL insurance, active WCB coverage, and a 3-year workmanship warranty on every Delta project.  [kitchen_delta, cabinet_delta]
--   service_areas   delta                          Free in-home consultation and written quote within 48 hours.  [kitchen_delta, cabinet_delta]
--   service_areas   langley                        All Langley projects include a 3-year workmanship warranty, written quotes with no hidden fees, and free on-si  [basement_langley, critical-load-panel_langley]
--   service_areas   langley                        All Langley projects include a 3-year workmanship warranty.  [critical-load-panel_langley]
--   service_areas   north-vancouver                $5M CGL insurance, active WCB coverage, and a 3-year workmanship warranty.  [kitchen_north-vancouver, basement_north-vancouver]
--   service_areas   north-vancouver                Free North Vancouver home renovation quotes within 48 hours.  [kitchen_north-vancouver, basement_north-vancouver]
--   service_areas   port-coquitlam                 All Port Coquitlam projects include permits, $5M CGL coverage, and a 3-year workmanship warranty.  [bathroom_port-coquitlam]
--   service_areas   port-coquitlam                 Free in-home consultation and written quote within 48 hours.  [bathroom_port-coquitlam]
--   service_areas   port-moody                     Free on-site quotes available within 48 hours.  [basement_port-moody, cabinet_port-moody, heat-pump-hvac_port-moody]
--   service_areas   port-moody                     Free estimates available within 48 hours.  [basement_port-moody, cabinet_port-moody, heat-pump-hvac_port-moody]
--   service_areas   richmond                       Our showroom is at 21300 Gordon Way, Unit 188, Richmond BC — walk-ins welcome.  [kitchen_richmond]
--   service_areas   richmond                       Walk-ins welcome Mon-Sat 9:30 AM-9 PM.  [kitchen_richmond]
--   service_areas   white-rock                     $5M CGL insurance, active WCB coverage, and a 3-year workmanship warranty.  [bathroom_white-rock]
--   service_areas   white-rock                     Free White Rock home renovation quotes within 48 hours.  [bathroom_white-rock]
--   services        basement                       Every basement project includes … and our 3-year workmanship warranty.  [basement_burnaby/langley/north-vancouver/port-moody]
--   services        kitchen                        Every kitchen reno includes … and our 3-year workmanship warranty.  [kitchen_richmond/delta/coquitlam/north-vancouver]
--   services        bathroom                       Every bathroom reno includes … and our 3-year workmanship warranty.  [bathroom_port-coquitlam/white-rock]
-- =============================================================================

\if :{?apply}
BEGIN;

-- 1) BACKUP — full copies of every row this pack can touch, taken inside the
--    same transaction, so they are exactly the pre-change state.
CREATE TABLE bclass_bak_20261212_trust_badges AS
  SELECT * FROM trust_badges;
CREATE TABLE bclass_bak_20261212_services AS
  SELECT * FROM services WHERE slug IN ('commercial', 'realtor', 'whole-house');
CREATE TABLE bclass_bak_20261212_service_benefits AS
  SELECT b.* FROM service_benefits b JOIN services s ON s.id = b.service_id WHERE s.slug IN ('commercial', 'realtor', 'whole-house');
CREATE TABLE bclass_bak_20261212_service_areas AS
  SELECT * FROM service_areas WHERE slug IN ('delta', 'maple-ridge', 'new-westminster', 'surrey', 'vancouver', 'west-vancouver', 'white-rock');
CREATE TABLE bclass_bak_20261212_faqs AS
  SELECT f.* FROM faqs f JOIN service_areas a ON a.id = f.service_area_id WHERE a.slug IN ('delta', 'maple-ridge', 'new-westminster', 'surrey', 'vancouver', 'west-vancouver', 'white-rock');
-- (Backups hold public site copy only — no customer data. Drop them once the
--  change has been verified live: DROP TABLE bclass_bak_20261212_*;)
\endif

-- 2) DRY-RUN (read-only)
CREATE TEMP TABLE bclass_edits (i int, tbl text, slug text, a text, b text);
INSERT INTO bclass_edits VALUES
  (1, 'service_areas', 'maple-ridge', '**3-year workmanship warranty** on all renovation work', '**Up to 3-year warranty** on plumbing and electrical work'),
  (2, 'service_areas', 'surrey', '**3-year workmanship warranty** on all renovation work', '**Up to 3-year warranty** on plumbing and electrical work'),
  (3, 'service_areas', 'delta', 'All Delta projects include permits, $5M CGL coverage, and a 3-year workmanship warranty.', 'All Delta projects include permits, $5M CGL coverage, and an up to 3-year warranty on plumbing and electrical work.'),
  (4, 'service_areas', 'delta', '所有三角洲项目均包含许可证办理、$5M CGL 公众责任险，以及 3 年工艺质保。', '所有三角洲项目均包含许可证办理、$5M CGL 公众责任险，以及水电工程最长 3 年保修。'),
  (5, 'service_areas', 'maple-ridge', '$5M CGL insurance, active WCB coverage, and a 3-year workmanship warranty.', '$5M CGL insurance, active WCB coverage, and an up to 3-year warranty on plumbing and electrical work.'),
  (6, 'service_areas', 'maple-ridge', '500 万加元的 CGL 保险、有效的 WCB 保险和 3 年工艺保修。', '500 万加元的 CGL 保险、有效的 WCB 保险和水电工程最长 3 年保修。'),
  (7, 'service_areas', 'maple-ridge', '500 萬加元的 CGL 保險、有效的 WCB 保險和 3 年工藝保固。', '500 萬加元的 CGL 保險、有效的 WCB 保險和水電工程最長 3 年保固。'),
  (8, 'service_areas', 'new-westminster', 'Every project comes with a 3-year workmanship warranty and transparent written quotes.', 'Every project comes with transparent written quotes, and plumbing and electrical work carries an up to 3-year warranty.'),
  (9, 'service_areas', 'new-westminster', '每个项目都附带 3 年工艺保修和透明的书面报价。', '每个项目都提供透明的书面报价，水电工程最长 3 年保修。'),
  (10, 'service_areas', 'new-westminster', '每個項目都附帶 3 年工藝保固和透明的書面報價。', '每個項目都提供透明的書面報價，水電工程最長 3 年保固。'),
  (11, 'service_areas', 'surrey', 'All Surrey projects include a 3-year workmanship warranty.', 'Plumbing and electrical work on Surrey projects carries an up to 3-year warranty.'),
  (12, 'service_areas', 'surrey', '所有 Surrey 项目均包含 3 年工艺保修、透明的书面报价和免费现场估价。', '所有 Surrey 项目均包含透明的书面报价和免费现场估价，水电工程最长 3 年保修。'),
  (13, 'service_areas', 'surrey', '所有 Surrey 項目均包含 3 年工藝保固、透明的書面報價和免費現場估價。', '所有 Surrey 項目均包含透明的書面報價和免費現場估價，水電工程最長 3 年保固。'),
  (14, 'service_areas', 'vancouver', 'Every project includes a 3-year workmanship warranty and a detailed written quote — no surprises, no hidden fees.', 'Every project includes a detailed written quote — no surprises, no hidden fees — and plumbing and electrical work carries an up to 3-year warranty.'),
  (15, 'service_areas', 'vancouver', '每个项目都包含 3 年工艺保修和详细的书面报价 - 没有意外，没有隐藏费用。', '每个项目都提供详细的书面报价 - 没有意外，没有隐藏费用；水电工程最长 3 年保修。'),
  (16, 'service_areas', 'vancouver', '每個項目都包含 3 年工藝保固和詳細的書面報價 - 沒有意外，沒有隱藏費用。', '每個項目都提供詳細的書面報價 - 沒有意外，沒有隱藏費用；水電工程最長 3 年保固。'),
  (17, 'service_areas', 'west-vancouver', 'Every project includes a 3-year workmanship warranty and a detailed written quote.', 'Every project includes a detailed written quote, and plumbing and electrical work carries an up to 3-year warranty.'),
  (18, 'service_areas', 'west-vancouver', '每个项目都包含 3 年工艺保修和详细的书面报价。', '每个项目都提供详细的书面报价，水电工程最长 3 年保修。'),
  (19, 'service_areas', 'west-vancouver', '每個項目都包含 3 年工藝保固和詳細的書面報價。', '每個項目都提供詳細的書面報價，水電工程最長 3 年保固。'),
  (20, 'service_areas', 'maple-ridge', 'Free Maple Ridge home renovation quotes within 48 hours.', 'Free Maple Ridge home renovation quotes: we reply within 24 hours, and written quotes follow within 2–7 business days, depending on project size.'),
  (21, 'service_areas', 'maple-ridge', '48 小时内免费提供枫树岭家居装修报价。', '免费提供枫树岭家居装修报价：24 小时内回复，书面报价 2–7 个工作日内送达，视项目大小而定。'),
  (22, 'service_areas', 'maple-ridge', '48 小時內免費提供楓樹嶺居家裝修報價。', '免費提供楓樹嶺居家裝修報價：24 小時內回覆，書面報價 2–7 個工作天內送達，視專案大小而定。'),
  (23, 'service_areas', 'white-rock', 'Free estimates are available within 48 hours for all White Rock and South Surrey projects.', 'Free estimates for all White Rock and South Surrey projects: we reply within 24 hours, and written quotes follow within 2–7 business days, depending on project size.'),
  (24, 'service_areas', 'white-rock', '48 小时内提供免费估价。', '提供免费估价：24 小时内回复，书面报价 2–7 个工作日内送达，视项目大小而定。'),
  (25, 'services', 'whole-house', '$5M CGL insurance, WorkSafeBC, and our 3-year workmanship warranty.', '$5M CGL insurance, WorkSafeBC, and our up to 3-year warranty on plumbing and electrical work.'),
  (26, 'services', 'whole-house', '500 万加元的 CGL 保险、WorkSafeBC 和我们的 3 年工艺保修。', '500 万加元的 CGL 保险、WorkSafeBC 和水电工程最长 3 年保修。'),
  (27, 'services', 'whole-house', '- 3-year workmanship warranty', '- Up to 3-year warranty on plumbing and electrical work'),
  (28, 'services', 'whole-house', '- 3年工艺保修', '- 水电工程最长 3 年保修'),
  (29, 'services', 'commercial', 'and a 2-year workmanship warranty.', 'and a 1-year warranty.'),
  (30, 'services', 'commercial', '和 2 年工艺保修。', '和 1 年保修。'),
  (31, 'services', 'realtor', 'Unlike traditional Realtors, we combine real estate expertise', 'Led by a licensed Realtor, we combine real estate expertise'),
  (32, 'services', 'realtor', '不同于传统房产经纪，我们不仅了解市场', '我们由持牌地产经纪主导，不仅了解市场'),
  (33, 'services', 'realtor', '不同於傳統房產經紀，我們不僅瞭解市場', '我們由持牌地產經紀主導，不僅瞭解市場'),
  (34, 'services', 'realtor', 'Kitchens and bathrooms consistently return 65–80% of renovation cost at resale.', 'Kitchens and bathrooms typically return 65–80% of renovation cost at resale, depending on the property and market.'),
  (35, 'services', 'realtor', '厨房和浴室装修在转售时通常能回收65–80%的投入成本。', '厨房和浴室装修在转售时通常能回收 65–80% 的投入成本，具体视房产和市场而定。'),
  (36, 'services', 'realtor', 'a formal written estimate from our team within 5 business days.', 'a formal written estimate from our team within 2–7 business days, depending on project size.'),
  (37, 'service_benefits', 'realtor', 'Up to $5M third-party liability insurance with up to 3 years warranty on workmanship', 'Up to $5M third-party liability insurance; up to 3-year warranty on plumbing and electrical work'),
  (38, 'service_benefits', 'realtor', '至多500万第三方责任保险，至多三年质保', '至多500万第三方责任保险，水电工程最长 3 年保修'),
  (39, 'service_benefits', 'realtor', '至多500萬第三方責任保險，至多三年質保', '至多500萬第三方責任保險，水電工程最長 3 年保固');

-- Every text cell the edits may touch, one row per (table, row id, column).
CREATE TEMP VIEW bclass_cells AS
  SELECT 'services'::text AS fam, s.slug, 'services'::text AS tbl, s.id, c.col, c.val
    FROM services s, LATERAL (VALUES ('description_en', s.description_en), ('description_zh', s.description_zh),
                                    ('long_description_en', s.long_description_en), ('long_description_zh', s.long_description_zh),
                                    ('dynamic_blocks', s.dynamic_blocks::text)) c(col, val)
  UNION ALL
  SELECT 'services', s.slug, 'services', s.id, 'loc.' || e.key, e.value FROM services s, jsonb_each_text(s.localizations) e
  UNION ALL
  SELECT 'service_benefits', s.slug, 'service_benefits', b.id, c.col, c.val
    FROM service_benefits b JOIN services s ON s.id = b.service_id,
         LATERAL (VALUES ('benefit_en', b.benefit_en), ('benefit_zh', b.benefit_zh)) c(col, val)
  UNION ALL
  SELECT 'service_benefits', s.slug, 'service_benefits', b.id, 'loc.' || e.key, e.value
    FROM service_benefits b JOIN services s ON s.id = b.service_id, jsonb_each_text(b.localizations) e
  UNION ALL
  SELECT 'service_areas', a.slug, 'service_areas', a.id, c.col, c.val
    FROM service_areas a, LATERAL (VALUES ('description_en', a.description_en), ('description_zh', a.description_zh),
                                         ('content_en', a.content_en), ('content_zh', a.content_zh),
                                         ('highlights_en', a.highlights_en), ('highlights_zh', a.highlights_zh),
                                         ('meta_title_en', a.meta_title_en::text), ('meta_title_zh', a.meta_title_zh::text),
                                         ('meta_description_en', a.meta_description_en::text), ('meta_description_zh', a.meta_description_zh::text)) c(col, val)
  UNION ALL
  SELECT 'service_areas', a.slug, 'service_areas', a.id, 'loc.' || e.key, e.value FROM service_areas a, jsonb_each_text(a.localizations) e
  UNION ALL
  SELECT 'service_areas', a.slug, 'faqs', f.id, c.col, c.val
    FROM faqs f JOIN service_areas a ON a.id = f.service_area_id,
         LATERAL (VALUES ('question_en', f.question_en::text), ('question_zh', f.question_zh::text),
                         ('answer_en', f.answer_en), ('answer_zh', f.answer_zh)) c(col, val)
  UNION ALL
  SELECT 'service_areas', a.slug, 'faqs', f.id, 'loc.' || e.key, e.value
    FROM faqs f JOIN service_areas a ON a.id = f.service_area_id, jsonb_each_text(f.localizations) e;

-- 2a) every cell each edit will change, with its hit count (expect 1 per cell)
CREATE TEMP VIEW bclass_hits AS
  SELECT e.i, e.tbl AS edit_tbl, e.slug, c.tbl, c.id, c.col,
         (length(c.val) - length(replace(c.val, e.a, ''))) / length(e.a) AS hits,
         (position(e.b IN c.val) > 0) AS new_already_present
    FROM bclass_edits e
    JOIN bclass_cells c ON c.slug = e.slug
                       AND c.fam = CASE WHEN e.tbl = 'service_benefits' THEN 'service_benefits' ELSE e.tbl END
   WHERE e.b <> '' AND position(e.a IN c.val) > 0;
SELECT i, slug, tbl, id, col, hits, new_already_present FROM bclass_hits ORDER BY i, tbl, col;

-- 2b) per edit: cells hit (must be >= 1), max hits in one cell (must be 1)
SELECT e.i, e.tbl, e.slug, left(e.a, 70) AS fragment,
       count(h.id) AS cells, coalesce(max(h.hits), 0) AS max_hits_per_cell,
       CASE WHEN count(h.id) = 0 THEN 'NOT FOUND' WHEN max(h.hits) > 1 THEN 'AMBIGUOUS' ELSE 'ok' END AS status
  FROM bclass_edits e LEFT JOIN bclass_hits h ON h.i = e.i
 GROUP BY e.i, e.tbl, e.slug, e.a ORDER BY e.i;

-- 2c) badges to deactivate (expect exactly 2 rows, is_active = true)
SELECT id, badge_en, badge_zh, display_order, is_active FROM trust_badges
 WHERE badge_en IN ('Ranking 3rd in Best of Vancouver', '3 Best Basement Remodeling Companies');

-- 2d) residue report — remaining keyword hits anywhere in these tables, all
--     locales (includes the deferred TEST A text and other-locale copies).
SELECT c.tbl, c.slug, c.col, left(regexp_replace(c.val, '\s+', ' ', 'g'), 160) AS sample
  FROM bclass_cells c
 WHERE c.val ~* '(workmanship|工艺保|工藝保|工艺质保|工藝質保|48 ?hours|48 ?小[时時]|walk-ins|best of vancouver|award-winning|屡获殊荣|屢獲殊榮|排名第三|5 business days|consistently return)'
 ORDER BY c.tbl, c.slug, c.col;

\if :{?apply}
-- 3) APPLY — one transaction (opened in section 1)
DO $$
DECLARE
  vh record; n int; bad int;
BEGIN
  -- guards: every edit found, never ambiguous, new text not already there
  SELECT count(*) INTO bad FROM (
    SELECT e.i FROM bclass_edits e LEFT JOIN bclass_hits h ON h.i = e.i
     GROUP BY e.i HAVING count(h.id) = 0 OR max(h.hits) > 1 OR bool_or(h.new_already_present)) x;
  IF bad > 0 THEN RAISE EXCEPTION 'bclass: % edit(s) not found, ambiguous or already applied — see 2b', bad; END IF;

  FOR vh IN SELECT x.*, e.a, e.b FROM bclass_hits x JOIN bclass_edits e ON e.i = x.i ORDER BY x.i, x.tbl, x.col LOOP
    IF vh.col LIKE 'loc.%' THEN
      EXECUTE format('UPDATE %I SET localizations = jsonb_set(localizations, ARRAY[$1], to_jsonb(replace(localizations->>$1, $2, $3))) WHERE id = $4', vh.tbl)
        USING substr(vh.col, 5), vh.a, vh.b, vh.id;
    ELSIF vh.col = 'dynamic_blocks' THEN
      EXECUTE 'UPDATE services SET dynamic_blocks = replace(dynamic_blocks::text, $1, $2)::jsonb WHERE id = $3' USING vh.a, vh.b, vh.id;
    ELSE
      EXECUTE format('UPDATE %I SET %I = replace(%I, $1, $2) WHERE id = $3', vh.tbl, vh.col, vh.col) USING vh.a, vh.b, vh.id;
    END IF;
    GET DIAGNOSTICS n = ROW_COUNT;
    IF n <> 1 THEN RAISE EXCEPTION 'bclass: edit % (% %.%) updated % rows', vh.i, vh.tbl, vh.id, vh.col, n; END IF;
  END LOOP;

  UPDATE trust_badges SET is_active = false
   WHERE badge_en IN ('Ranking 3rd in Best of Vancouver', '3 Best Basement Remodeling Companies') AND is_active;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 2 THEN RAISE EXCEPTION 'bclass: expected to deactivate 2 badges, got %', n; END IF;

  -- post-check: no edit's old fragment is left in its scope
  SELECT count(*) INTO bad FROM bclass_hits;
  IF bad > 0 THEN RAISE EXCEPTION 'bclass: % cell(s) still hold an old fragment', bad; END IF;
END $$;

SELECT badge_en, is_active FROM trust_badges ORDER BY display_order;
COMMIT;
\endif

-- 4) ROLLBACK: scripts/sql/bclass_facts_2026_12_12_rollback.sql restores every
--    touched column from the section-1 backup tables (explicit, by id).
