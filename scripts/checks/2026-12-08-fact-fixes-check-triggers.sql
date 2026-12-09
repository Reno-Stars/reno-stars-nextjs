-- READ-ONLY CHECK — fact corrections batch 2 (PR #421), review S9/S10.
-- Run on production ONLY after Ryan approves, by whoever holds production access:
--   psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f scripts/checks/2026-12-08-fact-fixes-check-triggers.sql
-- RUN IT WITH `psql -f` ONLY — NOT `pnpm db:query` (review N2): the trailing ROLLBACK in
-- this file ends the transaction db:query opened, yet db:query still prints "APPLIED".
-- (The nested BEGIN READ ONLY itself still holds there.) ($DATABASE_URL = the target database's
-- connection string, supplied by whoever runs it; never paste a real one into this file.)
-- Nothing here writes: SELECTs only, inside a READ ONLY transaction that is rolled back.
-- Kept in scripts/checks/ (not scripts/migrations/) so no migration applier ever picks it up.
--
-- Why: the fact-fix scripts must not move updated_at / content_updated_at (sitemap <lastmod>).
-- Each script aborts if a timestamp moves, but knowing BEFORE the dry-run is cheaper.
-- Expected on the 2026-08-12 snapshot: no rows from query 1 or query 2.
-- Any row from query 1 → stop and report before running parts 1–6b.

BEGIN READ ONLY;

-- 1. User triggers on the tables the fact-fix scripts write.
SELECT c.relname                              AS table_name,
       t.tgname                               AS trigger_name,
       CASE t.tgenabled WHEN 'O' THEN 'enabled' WHEN 'D' THEN 'disabled'
                        WHEN 'R' THEN 'replica' WHEN 'A' THEN 'always' END AS state,
       p.proname                              AS function_name,
       pg_get_triggerdef(t.oid)               AS definition
  FROM pg_trigger t
  JOIN pg_class c     ON c.oid = t.tgrelid
  JOIN pg_namespace n ON n.oid = c.relnamespace
  JOIN pg_proc p      ON p.oid = t.tgfoid
 WHERE NOT t.tgisinternal
   AND n.nspname = 'public'
   AND c.relname IN ('blog_posts', 'service_areas', 'service_benefits', 'services')
 ORDER BY 1, 2;

-- 2. Same, as information_schema reports it (event + timing per trigger).
SELECT event_object_table AS table_name, trigger_name, event_manipulation, action_timing, action_statement
  FROM information_schema.triggers
 WHERE event_object_schema = 'public'
   AND event_object_table IN ('blog_posts', 'service_areas', 'service_benefits', 'services')
 ORDER BY 1, 2, 3;

-- 3. Any trigger function in the database whose body mentions updated_at
--    (catches a generic "touch updated_at" function attached under another name).
SELECT n.nspname AS schema_name, p.proname AS function_name,
       (SELECT string_agg(c.relname || '.' || t.tgname, ', ')
          FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
         WHERE t.tgfoid = p.oid AND NOT t.tgisinternal) AS attached_to
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE p.prorettype = 'trigger'::regtype
   AND n.nspname NOT IN ('pg_catalog', 'information_schema')
   AND p.prosrc ~* 'updated_at|content_updated_at'
 ORDER BY 1, 2;

ROLLBACK;
