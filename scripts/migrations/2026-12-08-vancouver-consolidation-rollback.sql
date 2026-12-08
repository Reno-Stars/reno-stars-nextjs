-- ROLLBACK of scripts/migrations/2026-12-08-vancouver-consolidation.sql
--   pnpm db:query -f scripts/migrations/2026-12-08-vancouver-consolidation-rollback.sql
-- Restores the two fields to their pre-image (the archived CSV from the forward
-- script is the source of truth if anything else edited the row in between).
-- updated_at untouched. Afterwards: POST /api/revalidate {"type":"area","slug":"vancouver"}.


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
  n_new int;
  rows int;
BEGIN
  SELECT meta_title_zh, content_en, updated_at INTO r
    FROM service_areas WHERE slug = 'vancouver' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'service_areas slug=vancouver not found'; END IF;
  IF r.meta_title_zh IS DISTINCT FROM new_title THEN
    RAISE EXCEPTION 'meta_title_zh is not the migrated value: % — restore from the archive instead', r.meta_title_zh;
  END IF;
  n_new := (length(r.content_en) - length(replace(r.content_en, new_link, ''))) / length(new_link);
  IF n_new <> 2 THEN RAISE EXCEPTION 'expected exactly 2 migrated links, found % — restore from the archive instead', n_new; END IF;

  UPDATE service_areas
     SET meta_title_zh = old_title,
         content_en    = replace(content_en, new_link, old_link)
   WHERE slug = 'vancouver' AND meta_title_zh = new_title;
  GET DIAGNOSTICS rows = ROW_COUNT;
  IF rows <> 1 THEN RAISE EXCEPTION 'expected 1 row updated, got %', rows; END IF;

  IF (SELECT updated_at FROM service_areas WHERE slug = 'vancouver') IS DISTINCT FROM r.updated_at THEN
    RAISE EXCEPTION 'updated_at changed (trigger?) — aborting';
  END IF;
END $$;

