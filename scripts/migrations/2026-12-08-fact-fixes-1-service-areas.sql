-- Site-wide fact corrections, batch 2 (request final_v4, 2026-12-08) — DATA half, part 1.
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-1-service-areas.sql --dry-run
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-1-service-areas.sql
-- Rollback: scripts/migrations/2026-12-08-fact-fixes-1-service-areas-rollback.sql
--
-- 1. service_areas slug='vancouver' (/{locale}/areas/vancouver/):
--    V1  body "over 100 renovation projects across Vancouver" -> "many …" (number removed, Q1 A),
--        en / zh / zh-Hant as listed, plus the same sentence in the other 11 languages (request 0.3).
--    E1b metaTitle 100+ -> 900+ for fa / hi / pa / ru (listed), plus ar / ja / ko / vi (same field,
--        same number — request 0.3; drop the 'E1b+' rows if Captain wants only the listed four).
--    #420 changed meta_title_zh and two en links on this row; neither is touched here, and every
--    replacement is an exact sentence fragment that must occur exactly once in its field.
-- 2. service_benefits, realtor "700+ completed projects" -> 900+ in all 14 languages (E4).
--    The request calls this services.benefits; it is the service_benefits table.
--
-- updated_at is NOT touched (guarded). Trigger on these tables: not confirmed on production.
--
-- BEFORE running — archive (deploy step, on production, by the deploy runner):
--   \copy (SELECT slug, content_en, content_zh, localizations, meta_title_zh, updated_at
--            FROM service_areas WHERE slug = 'vancouver') TO 'fact_fixes_1_area_pre_2026-12-08.csv' CSV HEADER
--   \copy (SELECT b.* FROM service_benefits b JOIN services s ON s.id = b.service_id
--            WHERE s.slug = 'realtor') TO 'fact_fixes_1_benefits_pre_2026-12-08.csv' CSV HEADER
-- AFTER running — refresh the cache: {"type":"area","slug":"vancouver"} and the realtor service.

DO $$
DECLARE
  e record;
  cur text;
  n int;
  u0 timestamp;
  bid uuid;
BEGIN
  -- ---- service_areas slug='vancouver' ------------------------------------
  IF (SELECT count(*) FROM service_areas WHERE slug = 'vancouver') <> 1 THEN
    RAISE EXCEPTION 'service_areas slug=vancouver: expected exactly 1 row';
  END IF;
  SELECT updated_at INTO u0 FROM service_areas WHERE slug = 'vancouver' FOR UPDATE;

  FOR e IN SELECT * FROM (VALUES
    (1, 'V1', 'content_en', 'Reno Stars has completed over 100 renovation projects across Vancouver', 'Reno Stars has completed many renovation projects across Vancouver'),
    (2, 'V1', 'content_zh', 'Reno Stars 已在 Vancouver 完成了 100 多个翻新项目', 'Reno Stars 已在 Vancouver 完成了多个翻新项目'),
    (3, 'V1', 'loc.contentZhHant', 'Reno Stars 已在 Vancouver 完成了 100 多個翻新項目', 'Reno Stars 已在 Vancouver 完成了多個翻新項目'),
    (4, 'V1', 'loc.contentAr', 'أكملت Reno Stars أكثر من 100 مشروع تجديد عبر Vancouver', 'أكملت Reno Stars العديد من مشاريع التجديد عبر Vancouver'),
    (5, 'V1', 'loc.contentEs', 'Reno Stars ha completado más de 100 proyectos de renovación en todo Vancouver', 'Reno Stars ha completado muchos proyectos de renovación en todo Vancouver'),
    (6, 'V1', 'loc.contentFa', 'Reno Stars بیش از 100 پروژه نوسازی را در سراسر Vancouver تکمیل کرد', 'Reno Stars پروژه‌های نوسازی بسیاری را در سراسر Vancouver تکمیل کرد'),
    (7, 'V1', 'loc.contentFr', 'Reno Stars a réalisé plus de 100 projets de rénovation à Vancouver', 'Reno Stars a réalisé de nombreux projets de rénovation à Vancouver'),
    (8, 'V1', 'loc.contentHi', 'Reno Stars ने Vancouver में 100 से अधिक नवीनीकरण परियोजनाएं पूरी की हैं', 'Reno Stars ने Vancouver में कई नवीनीकरण परियोजनाएं पूरी की हैं'),
    (9, 'V1', 'loc.contentJa', 'Vancouver 全体で 100 を超える改修プロジェクトを完了しました', 'Vancouver 全体で数多くの改修プロジェクトを完了しました'),
    (10, 'V1', 'loc.contentKo', 'Vancouver 전역에서 100개 이상의 개조 프로젝트를 완료했습니다', 'Vancouver 전역에서 많은 개조 프로젝트를 완료했습니다'),
    (11, 'V1', 'loc.contentPa', 'Reno Stars ਨੇ ਪੂਰੇ Vancouver ਵਿੱਚ 100 ਤੋਂ ਵੱਧ ਮੁਰੰਮਤ ਦੇ ਪ੍ਰੋਜੈਕਟ ਪੂਰੇ ਕੀਤੇ ਹਨ', 'Reno Stars ਨੇ ਪੂਰੇ Vancouver ਵਿੱਚ ਕਈ ਮੁਰੰਮਤ ਦੇ ਪ੍ਰੋਜੈਕਟ ਪੂਰੇ ਕੀਤੇ ਹਨ'),
    (12, 'V1', 'loc.contentRu', 'Reno Stars завершил более 100 проектов реконструкции', 'Reno Stars завершил множество проектов реконструкции'),
    (13, 'V1', 'loc.contentTl', 'Nakumpleto na ng Reno Stars ang mahigit 100 proyekto ng renovasyon', 'Nakumpleto na ng Reno Stars ang maraming proyekto ng renovasyon'),
    (14, 'V1', 'loc.contentVi', 'Reno Stars đã hoàn thành hơn 100 dự án cải tạo', 'Reno Stars đã hoàn thành nhiều dự án cải tạo'),
    (15, 'E1b', 'loc.metaTitleFa', 'شرکت نوسازی Vancouver | 100+ پروژه | Reno Stars', 'شرکت نوسازی Vancouver | 900+ پروژه | Reno Stars'),
    (16, 'E1b', 'loc.metaTitleHi', 'Vancouver नवीनीकरण कंपनी | 100+ परियोजनाएं | Reno Stars', 'Vancouver नवीनीकरण कंपनी | 900+ परियोजनाएं | Reno Stars'),
    (17, 'E1b', 'loc.metaTitlePa', 'Vancouver ਮੁਰੰਮਤ ਕੰਪਨੀ | 100+ ਪ੍ਰੋਜੈਕਟ | Reno Stars', 'Vancouver ਮੁਰੰਮਤ ਕੰਪਨੀ | 900+ ਪ੍ਰੋਜੈਕਟ | Reno Stars'),
    (18, 'E1b', 'loc.metaTitleRu', 'Vancouver Ремонтная компания | 100+ проектов | Reno Stars', 'Vancouver Ремонтная компания | 900+ проектов | Reno Stars'),
    (19, 'E1b+', 'loc.metaTitleAr', 'شركة تجديد Vancouver | أكثر من 100 مشروع | Reno Stars', 'شركة تجديد Vancouver | أكثر من 900 مشروع | Reno Stars'),
    (20, 'E1b+', 'loc.metaTitleJa', 'リフォーム会社 | Vancouver 100以上のプロジェクト | Reno Stars', 'リフォーム会社 | Vancouver 900以上のプロジェクト | Reno Stars'),
    (21, 'E1b+', 'loc.metaTitleKo', 'Vancouver 리노베이션 회사 | 100개 이상의 프로젝트 | Reno Stars', 'Vancouver 리노베이션 회사 | 900개 이상의 프로젝트 | Reno Stars'),
    (22, 'E1b+', 'loc.metaTitleVi', 'Công Ty Cải Tạo Vancouver | Hơn 100 dự án | Reno Stars', 'Công Ty Cải Tạo Vancouver | Hơn 900 dự án | Reno Stars')
  ) AS v(i, tag, fld, a, b) ORDER BY i
  LOOP
    cur := CASE e.fld WHEN 'content_en' THEN (SELECT content_en FROM service_areas WHERE slug = 'vancouver')
                      WHEN 'content_zh' THEN (SELECT content_zh FROM service_areas WHERE slug = 'vancouver')
                      ELSE (SELECT localizations ->> substr(e.fld, 5) FROM service_areas WHERE slug = 'vancouver') END;
    IF cur IS NULL THEN RAISE EXCEPTION '[%] vancouver.% is missing', e.tag, e.fld; END IF;
    n := (length(cur) - length(replace(cur, e.a, ''))) / length(e.a);
    IF n <> 1 THEN RAISE EXCEPTION '[%] vancouver.% : expected the old text exactly once, found %', e.tag, e.fld, n; END IF;
    IF strpos(cur, e.b) > 0 THEN RAISE EXCEPTION '[%] vancouver.% : new text already present', e.tag, e.fld; END IF;
    RAISE NOTICE '[%] vancouver.% : % -> %', e.tag, e.fld, e.a, e.b;
    IF e.fld = 'content_en' THEN
      UPDATE service_areas SET content_en = replace(content_en, e.a, e.b) WHERE slug = 'vancouver';
    ELSIF e.fld = 'content_zh' THEN
      UPDATE service_areas SET content_zh = replace(content_zh, e.a, e.b) WHERE slug = 'vancouver';
    ELSE
      UPDATE service_areas SET localizations = jsonb_set(localizations, ARRAY[substr(e.fld, 5)],
             to_jsonb(replace(localizations ->> substr(e.fld, 5), e.a, e.b))) WHERE slug = 'vancouver';
    END IF;
  END LOOP;
  IF (SELECT updated_at FROM service_areas WHERE slug = 'vancouver') IS DISTINCT FROM u0 THEN
    RAISE EXCEPTION 'service_areas.updated_at moved (trigger?) — aborting so sitemap lastmod does not change';
  END IF;

  -- ---- service_benefits: realtor "700+ completed projects" (no slug on this table: located by service + value)
  SELECT b.id INTO bid FROM service_benefits b JOIN services s ON s.id = b.service_id
   WHERE s.slug = 'realtor' AND b.benefit_en = '700+ completed projects';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 OR (SELECT count(*) FROM service_benefits b JOIN services s ON s.id = b.service_id
                 WHERE s.slug = 'realtor' AND b.benefit_en = '700+ completed projects') <> 1 THEN
    RAISE EXCEPTION 'realtor benefit 700+ completed projects: expected exactly 1 row';
  END IF;
  FOR e IN SELECT * FROM (VALUES
    (1, 'benefit_en', '700+ completed projects', '900+ completed projects'),
    (2, 'benefit_zh', '700+项目顺利完工', '900+项目顺利完工'),
    (3, 'benefitAr', 'أكثر من 700 مشروع مكتمل', 'أكثر من 900 مشروع مكتمل'),
    (4, 'benefitEs', 'Más de 700 proyectos completados', 'Más de 900 proyectos completados'),
    (5, 'benefitFa', 'بیش از 700 پروژه تکمیل شده', 'بیش از 900 پروژه تکمیل شده'),
    (6, 'benefitFr', 'Plus de 700 projets réalisés', 'Plus de 900 projets réalisés'),
    (7, 'benefitHi', '700+ पूर्ण परियोजनाएँ', '900+ पूर्ण परियोजनाएँ'),
    (8, 'benefitJa', '700件以上の完了プロジェクト', '900件以上の完了プロジェクト'),
    (9, 'benefitKo', '700개 이상의 완료된 프로젝트', '900개 이상의 완료된 프로젝트'),
    (10, 'benefitPa', '700+ ਮੁਕੰਮਲ ਹੋਏ ਪ੍ਰੋਜੈਕਟ', '900+ ਮੁਕੰਮਲ ਹੋਏ ਪ੍ਰੋਜੈਕਟ'),
    (11, 'benefitRu', '700+ реализованных проектов', '900+ реализованных проектов'),
    (12, 'benefitTl', '700+ natapos na mga proyekto', '900+ natapos na mga proyekto'),
    (13, 'benefitVi', 'Hơn 700 dự án đã hoàn thành', 'Hơn 900 dự án đã hoàn thành'),
    (14, 'benefitZhHant', '700+項目順利完工', '900+項目順利完工')
  ) AS v(i, fld, a, b) ORDER BY i
  LOOP
    cur := CASE e.fld WHEN 'benefit_en' THEN (SELECT benefit_en FROM service_benefits WHERE id = bid)
                      WHEN 'benefit_zh' THEN (SELECT benefit_zh FROM service_benefits WHERE id = bid)
                      ELSE (SELECT localizations ->> e.fld FROM service_benefits WHERE id = bid) END;
    IF cur IS DISTINCT FROM e.a THEN
      RAISE EXCEPTION '[E4] realtor benefit % is not the expected pre-image: %', e.fld, cur;
    END IF;
    RAISE NOTICE '[E4] realtor benefit % : % -> %', e.fld, e.a, e.b;
    IF e.fld = 'benefit_en' THEN
      UPDATE service_benefits SET benefit_en = e.b WHERE id = bid AND benefit_en = e.a;
    ELSIF e.fld = 'benefit_zh' THEN
      UPDATE service_benefits SET benefit_zh = e.b WHERE id = bid AND benefit_zh = e.a;
    ELSE
      UPDATE service_benefits SET localizations = jsonb_set(localizations, ARRAY[e.fld], to_jsonb(e.b::text))
       WHERE id = bid AND localizations ->> e.fld = e.a;
    END IF;
    GET DIAGNOSTICS n = ROW_COUNT;
    IF n <> 1 THEN RAISE EXCEPTION '[E4] % : expected 1 row updated, got %', e.fld, n; END IF;
  END LOOP;
  RAISE NOTICE '2026-12-08-fact-fixes-1-service-areas.sql: vancouver area % field(s), realtor benefit % field(s); all guards passed', 22, 14;
END $$;
