-- Rollback for scripts/sql/bclass_facts_2026_12_12.sql (B-class facts, 2026-12-12).
-- Restores, by id, every column the forward pack can change, from the backup
-- tables it created. One transaction; aborts if a backup table is missing.
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f scripts/sql/bclass_facts_2026_12_12_rollback.sql
-- Then revalidate the same paths as after the forward run (never a TEST A path).
BEGIN;

UPDATE trust_badges t SET is_active = b.is_active
  FROM bclass_bak_20261212_trust_badges b WHERE t.id = b.id AND t.is_active IS DISTINCT FROM b.is_active;

UPDATE services t SET description_en = b.description_en, description_zh = b.description_zh,
       long_description_en = b.long_description_en, long_description_zh = b.long_description_zh,
       localizations = b.localizations, dynamic_blocks = b.dynamic_blocks
  FROM bclass_bak_20261212_services b WHERE t.id = b.id;

UPDATE service_benefits t SET benefit_en = b.benefit_en, benefit_zh = b.benefit_zh, localizations = b.localizations
  FROM bclass_bak_20261212_service_benefits b WHERE t.id = b.id;

UPDATE service_areas t SET description_en = b.description_en, description_zh = b.description_zh,
       content_en = b.content_en, content_zh = b.content_zh,
       highlights_en = b.highlights_en, highlights_zh = b.highlights_zh,
       meta_title_en = b.meta_title_en, meta_title_zh = b.meta_title_zh,
       meta_description_en = b.meta_description_en, meta_description_zh = b.meta_description_zh,
       localizations = b.localizations
  FROM bclass_bak_20261212_service_areas b WHERE t.id = b.id;

UPDATE faqs t SET question_en = b.question_en, question_zh = b.question_zh,
       answer_en = b.answer_en, answer_zh = b.answer_zh, localizations = b.localizations
  FROM bclass_bak_20261212_faqs b WHERE t.id = b.id;

-- Check before COMMIT: the badges are active again and the copy is back.
SELECT badge_en, is_active FROM trust_badges ORDER BY display_order;
COMMIT;
-- Caveat: any admin edit made to these rows AFTER the forward run is overwritten
-- too (whole columns are restored). Run the rollback promptly or diff first:
--   SELECT slug FROM services s JOIN bclass_bak_20261212_services b USING (id)
--    WHERE s.updated_at IS DISTINCT FROM b.updated_at;
