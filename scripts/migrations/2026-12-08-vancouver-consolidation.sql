-- Vancouver core-keyword consolidation, batch 1 — DATA half (code half is in the same PR).
--   pnpm db:query -f scripts/migrations/2026-12-08-vancouver-consolidation.sql
-- Rollback: scripts/migrations/2026-12-08-vancouver-consolidation-rollback.sql
--
-- Changes exactly two fields of ONE row, service_areas slug='vancouver':
--   1. meta_title_zh  '温哥华装修承包商2026 | 100+项目 | Reno Stars'
--                   → '温哥华装修承包商2026 | 900+项目 | Reno Stars'      (/zh/areas/vancouver/ <title>)
--   2. content_en     the TWO markdown links
--                     [Kitchen Renovation Vancouver](/en/services/kitchen/vancouver/)
--                     (the bullet list item and the first "Our Vancouver renovation
--                     services:" chip) → [Kitchen Renovation Vancouver](/en/services/kitchen/)
--                   Anchor text unchanged; every other link on those lines unchanged.
-- content_zh and localizations are NOT touched (Q2: links change on EN only).
-- updated_at is NOT touched: the /areas/vancouver/ sitemap <lastmod> of all three
-- locales comes from this row's time, and only /zh/ and /en/ content changes here.
-- (No trigger on service_areas as of this writing — re-check: the guard below aborts
--  if updated_at moved.)
--
-- BEFORE running — archive the row (deploy step, not done by the PR author, who has
-- no production DB access):
--   \copy (SELECT slug, meta_title_zh, content_en, localizations, updated_at
--            FROM service_areas WHERE slug = 'vancouver') TO 'vancouver_service_area_pre_2026-12-08.csv' CSV HEADER
-- AFTER running — refresh the cache (tags service-areas, area:vancouver):
--   POST /api/revalidate  {"type":"area","slug":"vancouver"}   (Bearer REVALIDATE_SECRET)
--
-- db-query wraps the file in ONE transaction (and --dry-run rolls it back), so no
-- BEGIN/COMMIT here. Every check aborts it: nothing is written unless the row
-- matches the expected pre-image exactly.


-- Note: db-query prints "0 row(s) changed" for a DO block (its UPDATE count is not
-- surfaced); the block itself aborts unless exactly 1 row changed. Verify with:
--   SELECT meta_title_zh, md5(content_en), updated_at FROM service_areas WHERE slug='vancouver';

DO $$
DECLARE
  old_link CONSTANT text := '[Kitchen Renovation Vancouver](/en/services/kitchen/vancouver/)';
  new_link CONSTANT text := '[Kitchen Renovation Vancouver](/en/services/kitchen/)';
  old_title CONSTANT text := '温哥华装修承包商2026 | 100+项目 | Reno Stars';
  new_title CONSTANT text := '温哥华装修承包商2026 | 900+项目 | Reno Stars';
  r record;
  n_old int;
  n_new int;
  rows int;
BEGIN
  SELECT meta_title_zh, content_en, updated_at INTO r
    FROM service_areas WHERE slug = 'vancouver' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'service_areas slug=vancouver not found'; END IF;
  IF r.meta_title_zh IS DISTINCT FROM old_title THEN
    RAISE EXCEPTION 'meta_title_zh is not the expected pre-image: %', r.meta_title_zh;
  END IF;
  n_old := (length(r.content_en) - length(replace(r.content_en, old_link, ''))) / length(old_link);
  n_new := (length(r.content_en) - length(replace(r.content_en, new_link, ''))) / length(new_link);
  IF n_old <> 2 THEN RAISE EXCEPTION 'expected exactly 2 occurrences of the kitchen/vancouver link, found %', n_old; END IF;
  IF n_new <> 0 THEN RAISE EXCEPTION 'content_en already contains % of the new link — rollback would not be exact', n_new; END IF;

  UPDATE service_areas
     SET meta_title_zh = new_title,
         content_en    = replace(content_en, old_link, new_link)
   WHERE slug = 'vancouver' AND meta_title_zh = old_title;
  GET DIAGNOSTICS rows = ROW_COUNT;
  IF rows <> 1 THEN RAISE EXCEPTION 'expected 1 row updated, got %', rows; END IF;

  IF (SELECT updated_at FROM service_areas WHERE slug = 'vancouver') IS DISTINCT FROM r.updated_at THEN
    RAISE EXCEPTION 'updated_at changed (trigger?) — aborting so sitemap lastmod does not move on all locales';
  END IF;
END $$;

