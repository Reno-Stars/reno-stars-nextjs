-- Site-wide fact corrections, batch 2 (request final_v4, 2026-12-08) — DATA half, part 2.
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-2-blog-local.sql --dry-run   # rolls back; prints every hit with context (NOTICE lines)
--   pnpm db:query -f scripts/migrations/2026-12-08-fact-fixes-2-blog-local.sql
-- Rollback: scripts/migrations/2026-12-08-fact-fixes-2-blog-local-rollback.sql
-- v4 (2026-12-08, DI-78): edits #24, #26, #27 (C-kitchen-layout) and #31 (C-company-zh Ko) now end
-- BEFORE the link that follows the sentence: production stores <a href=…> HTML there, not the
-- markdown [text](url) the snapshot had. Same replacement (700/100 -> 900), unique in the row.
--
-- Blog rows that ARE in the 2026-08-12 local snapshot (company totals 4.2 / X3 / N1-N2, years G5 / G7):
-- every old string below was taken from that snapshot, and its exact count is asserted.
--
-- Rows are located by SLUG (no row ids: the PR author has no production access).
-- Guards — any failure aborts the whole file (db-query runs it as ONE transaction):
--   * the slug exists exactly once;
--   * the old text occurs exactly the number of times it occurs in the 2026-08-12 snapshot;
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
--            FROM blog_posts WHERE slug IN ('diy-vs-contractor-renovation-vancouver-2026', 'how-much-does-kitchen-renovation-cost-vancouver-2026', 'building-across-bc-new-construction-vs-renovation-2026', 'kitchen-layout-planning-vancouver-2026', 'how-to-choose-renovation-company-zh', 'apartment-building-renovation-vancouver-2026', 'burnaby-bathroom-renovation-guide-2026', 'kitchen-lighting-design-vancouver-2026', 'how-to-choose-renovation-contractor-vancouver'))
--     TO 'fact_fixes_2_pre_2026-12-08.csv' CSV HEADER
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
    (1, 'X3', 'diy-vs-contractor-renovation-vancouver-2026', '*', 'x', 'We have completed over 200 residential renovations acr', 'We have completed 900+ residential renovations acr', NULL, NULL, 9, 1),
    (2, 'X3', 'diy-vs-contractor-renovation-vancouver-2026', '*', 'x', '我们已在 Metro Vancouver 完成了 200 多项住宅装修。以下是我们了解到的 DIY 的成功之处和', '我们已在 Metro Vancouver 完成了 900 多项住宅装修。以下是我们了解到的 DIY 的成功之处和', NULL, NULL, 1, 1),
    (3, 'X3', 'diy-vs-contractor-renovation-vancouver-2026', '*', 'x', 'za. Hemos completado más de 200 renovaciones residenciales ', 'za. Hemos completado más de 900 renovaciones residenciales ', NULL, NULL, 1, 1),
    (4, 'X3', 'diy-vs-contractor-renovation-vancouver-2026', '*', 'x', '줄일 수 있습니다. 우리는 메트로 밴쿠버 전역에서 200개 이상의 주거용 개조 공사를 완료했습니다. DIY', '줄일 수 있습니다. 우리는 메트로 밴쿠버 전역에서 900개 이상의 주거용 개조 공사를 완료했습니다. DIY', NULL, NULL, 1, 1),
    (5, 'X3', 'diy-vs-contractor-renovation-vancouver-2026', '*', 'x', 'atapos na namin ang mahigit 200 residential renovation sa M', 'atapos na namin ang mahigit 900 residential renovation sa M', NULL, NULL, 1, 1),
    (6, 'X3', 'diy-vs-contractor-renovation-vancouver-2026', '*', 'x', 'Chúng tôi đã hoàn thành hơn 200 công trình cải tạo khu dân ', 'Chúng tôi đã hoàn thành hơn 900 công trình cải tạo khu dân ', NULL, NULL, 1, 1),
    (7, 'N1', 'how-much-does-kitchen-renovation-cost-vancouver-2026', '*', 'x', 'ers. Our team has completed over 700 kitchen renovations across Metro Vancouver, fro', 'ers. Our team has completed 900+ renovation projects across Metro Vancouver, fro', NULL, NULL, 1, 1),
    (8, 'N2', 'how-much-does-kitchen-renovation-cost-vancouver-2026', '*', 'x', '详细报价</strong>。我们的团队在大温哥华地区完成超过700个厨房装修项目，从 Minoru Oaks 公寓到 Kerrisdal', '详细报价</strong>。我们的团队在大温哥华地区完成超过900个装修项目，从 Minoru Oaks 公寓到 Kerrisdal', NULL, NULL, 1, 1),
    (9, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', ' of Metro Vancouver. Across 700+ completed projects, Reno S', ' of Metro Vancouver. Across 900+ completed projects, Reno S', NULL, NULL, 1, 1),
    (10, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', '造那些已经建成、往往仍有人居住的住宅与商业空间。在超过 700 个已完成项目中，聚星装修（Reno Stars）专注于', '造那些已经建成、往往仍有人居住的住宅与商业空间。在超过 900 个已完成项目中，聚星装修（Reno Stars）专注于', NULL, NULL, 1, 1),
    (11, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'ة مترو فانكوفر. عبر أكثر من 700 مشروع مكتمل، تخصصت Reno Sta', 'ة مترو فانكوفر. عبر أكثر من 900 مشروع مكتمل، تخصصت Reno Sta', NULL, NULL, 1, 1),
    (12, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', ' Metro Vancouver. En más de 700 proyectos completados, Reno', ' Metro Vancouver. En más de 900 proyectos completados, Reno', NULL, NULL, 1, 1),
    (13, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'بقیه مترو ونکوور. در بیش از 700 پروژه تکمیل شده، Reno Stars', 'بقیه مترو ونکوور. در بیش از 900 پروژه تکمیل شده، Reno Stars', NULL, NULL, 1, 1),
    (14, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'ancouver. À travers plus de 700 projets réalisés, Reno Star', 'ancouver. À travers plus de 900 projets réalisés, Reno Star', NULL, NULL, 1, 1),
    (15, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'ों में तंग शहरी इलाकों में। 700 से अधिक पूर्ण परियोजनाओं मे', 'ों में तंग शहरी इलाकों में। 900 से अधिक पूर्ण परियोजनाओं मे', NULL, NULL, 1, 1),
    (16, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'スペースを変革することです。 Reno Stars は、700 以上の完了プロジェクトを通じて、リノベーションの専門知', 'スペースを変革することです。 Reno Stars は、900 以上の完了プロジェクトを通じて、リノベーションの専門知', NULL, NULL, 1, 1),
    (17, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', '어 있는 주택과 상업 공간을 변화시키는 것입니다. 700개 이상의 완료된 프로젝트에서 Reno Stars는', '어 있는 주택과 상업 공간을 변화시키는 것입니다. 900개 이상의 완료된 프로젝트에서 Reno Stars는', NULL, NULL, 1, 1),
    (18, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', ' ਅਕਸਰ ਅਜੇ ਵੀ ਕਬਜ਼ੇ ਵਿੱਚ ਹਨ। 700+ ਮੁਕੰਮਲ ਹੋਏ ਪ੍ਰੋਜੈਕਟਾਂ ਵਿੱਚ', ' ਅਕਸਰ ਅਜੇ ਵੀ ਕਬਜ਼ੇ ਵਿੱਚ ਹਨ। 900+ ਮੁਕੰਮਲ ਹੋਏ ਪ੍ਰੋਜੈਕਟਾਂ ਵਿੱਚ', NULL, NULL, 1, 1),
    (19, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'о Ванкувер. Среди более чем 700 завершенных проектов Reno S', 'о Ванкувер. Среди более чем 900 завершенных проектов Reno S', NULL, NULL, 1, 1),
    (20, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'ro Vancouver. Sa kabuuan ng 700+ nakumpletong proyekto, ang', 'ro Vancouver. Sa kabuuan ng 900+ nakumpletong proyekto, ang', NULL, NULL, 1, 1),
    (21, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', 'a Metro Vancouver. Trên hơn 700 dự án đã hoàn thành, Reno S', 'a Metro Vancouver. Trên hơn 900 dự án đã hoàn thành, Reno S', NULL, NULL, 1, 1),
    (22, 'C-building', 'building-across-bc-new-construction-vs-renovation-2026', '*', 'x', '城市地塊上已經矗立的、通常仍被佔用的住宅和商業空間。在 700 多個已完成的專案中，聚星裝修（Reno Stars） ', '城市地塊上已經矗立的、通常仍被佔用的住宅和商業空間。在 900 多個已完成的專案中，聚星裝修（Reno Stars） ', NULL, NULL, 1, 1),
    (23, 'C-kitchen-layout', 'kitchen-layout-planning-vancouver-2026', '*', 'x', 'nsultation. We''ve completed 700+ projects across Metro Vanc', 'nsultation. We''ve completed 900+ projects across Metro Vanc', NULL, NULL, 9, 1),
    (24, 'C-kitchen-layout', 'kitchen-layout-planning-vancouver-2026', '*', 'x', '我们已经在 Metro Vancouver 完成了 700 多个项目，其中包括', '我们已经在 Metro Vancouver 完成了 900 多个项目，其中包括', NULL, NULL, 1, 1),
    (25, 'C-kitchen-layout', 'kitchen-layout-planning-vancouver-2026', '*', 'x', 'io. Hemos completado más de 700 proyectos en Metro Vancouve', 'io. Hemos completado más de 900 proyectos en Metro Vancouve', NULL, NULL, 1, 1),
    (26, 'C-kitchen-layout', 'kitchen-layout-planning-vancouver-2026', '*', 'x', 'हमने Metro Vancouver में 700+ परियोजनाएं पूरी की हैं, जि', 'हमने Metro Vancouver में 900+ परियोजनाएं पूरी की हैं, जि', NULL, NULL, 1, 1),
    (27, 'C-kitchen-layout', 'kitchen-layout-planning-vancouver-2026', '*', 'x', '을 포함하여 메트로 밴쿠버 전역에서 700개 이상의 프로젝트를 완료했습니다. 우리는 귀하의 ', '을 포함하여 메트로 밴쿠버 전역에서 900개 이상의 프로젝트를 완료했습니다. 우리는 귀하의 ', NULL, NULL, 1, 1),
    (28, 'C-kitchen-layout', 'kitchen-layout-planning-vancouver-2026', '*', 'x', 'Chúng tôi đã hoàn thành hơn 700 dự án trên khắp Metro Vanco', 'Chúng tôi đã hoàn thành hơn 900 dự án trên khắp Metro Vanco', NULL, NULL, 1, 1),
    (29, 'C-company-zh', 'how-to-choose-renovation-company-zh', '*', 'x', 'r workmanship warranty. Our 100+ completed projects across ', 'r workmanship warranty. Our 900+ completed projects across ', NULL, NULL, 9, 1),
    (30, 'C-company-zh', 'how-to-choose-renovation-company-zh', '*', 'x', ' de 3 años. Nuestros más de 100 proyectos completados en Me', ' de 3 años. Nuestros más de 900 proyectos completados en Me', NULL, NULL, 1, 1),
    (31, 'C-company-zh', 'how-to-choose-renovation-company-zh', '*', 'x', '메트로 밴쿠버 전역에서 완료된 100개 이상의 프로젝트가 이를 대변합니다. ', '메트로 밴쿠버 전역에서 완료된 900개 이상의 프로젝트가 이를 대변합니다. ', NULL, NULL, 1, 1),
    (32, 'C-company-zh', 'how-to-choose-renovation-company-zh', '*', 'x', 'y sa pagkakagawa. Ang aming 100+ natapos na mga proyekto sa', 'y sa pagkakagawa. Ang aming 900+ natapos na mga proyekto sa', NULL, NULL, 1, 1),
    (33, 'C-company-zh', 'how-to-choose-renovation-company-zh', '*', 'x', 'hề 3 năm cho mọi dự án. Hơn 100 dự án đã hoàn thành của chú', 'hề 3 năm cho mọi dự án. Hơn 900 dự án đã hoàn thành của chú', NULL, NULL, 1, 1),
    (34, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', 'We''ve completed over 100 residential projects across', 'We''ve completed 900+ residential projects across', NULL, NULL, 7, 1),
    (35, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', '我们在大温完成了100多个住宅项目，包括众多公寓单元翻新。我们的经验包括：', '我们在大温完成了900多个住宅项目，包括众多公寓单元翻新。我们的经验包括：', NULL, NULL, 1, 1),
    (36, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', 'Hemos completado más de 100 proyectos residenciales en ', 'Hemos completado más de 900 proyectos residenciales en ', NULL, NULL, 1, 1),
    (37, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', 'Nous avons réalisé plus de 100 projets résidentiels dans l', 'Nous avons réalisé plus de 900 projets résidentiels dans l', NULL, NULL, 1, 1),
    (38, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', 'हमने Metro Vancouver में 100 से अधिक आवासीय परियोजनाएं प', 'हमने Metro Vancouver में 900 से अधिक आवासीय परियोजनाएं प', NULL, NULL, 1, 1),
    (39, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', '및 아파트 개조를 포함하여 메트로 밴쿠버 전역에서 100개 이상의 주거용 프로젝트를 완료했습니다. 우리의 ', '및 아파트 개조를 포함하여 메트로 밴쿠버 전역에서 900개 이상의 주거용 프로젝트를 완료했습니다. 우리의 ', NULL, NULL, 1, 1),
    (40, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', 'ਅਸੀਂ Metro Vancouver ਵਿੱਚ 100 ਤੋਂ ਵੱਧ ਰਿਹਾਇਸ਼ੀ ਪ੍ਰੋਜੈਕਟਾਂ', 'ਅਸੀਂ Metro Vancouver ਵਿੱਚ 900 ਤੋਂ ਵੱਧ ਰਿਹਾਇਸ਼ੀ ਪ੍ਰੋਜੈਕਟਾਂ', NULL, NULL, 1, 1),
    (41, 'C-apartment', 'apartment-building-renovation-vancouver-2026', '*', 'x', 'Chúng tôi đã hoàn thành hơn 100 dự án khu dân cư trên khắp ', 'Chúng tôi đã hoàn thành hơn 900 dự án khu dân cư trên khắp ', NULL, NULL, 1, 1),
    (42, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', 'enovations in Burnaby since 2020.', 'enovations in Burnaby since 2021.', NULL, NULL, 5, 1),
    (43, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', '成本与其他 Metro Vancouver 城市相当。自2020年以来，Reno Stars已在Burnaby完成了25', '成本与其他 Metro Vancouver 城市相当。自2021年以来，Reno Stars已在Burnaby完成了25', NULL, NULL, 1, 1),
    (44, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', 's de baños en Burnaby desde 2020. ### ¿Cuánto tiempo lleva l', 's de baños en Burnaby desde 2021. ### ¿Cuánto tiempo lleva l', NULL, NULL, 1, 1),
    (45, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', 'کوور است. Reno Stars از سال 2020 بیش از 25 بازسازی حمام را د', 'کوور است. Reno Stars از سال 2021 بیش از 25 بازسازی حمام را د', NULL, NULL, 1, 1),
    (46, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', 'le de bain à Burnaby depuis 2020. ### Combien de temps prend', 'le de bain à Burnaby depuis 2021. ### Combien de temps prend', NULL, NULL, 1, 1),
    (47, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', ' के बराबर है। Reno Stars ने 2020 से Burnaby में 25+ बाथरूम न', ' के बराबर है। Reno Stars ने 2021 से Burnaby में 25+ बाथरूम न', NULL, NULL, 1, 1),
    (48, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', '쿠버 자치단체와 동일합니다. Reno Stars는 2020년부터 버나비에서 25건 이상의 욕실 개조 작업을 ', '쿠버 자치단체와 동일합니다. Reno Stars는 2021년부터 버나비에서 25건 이상의 욕실 개조 작업을 ', NULL, NULL, 1, 1),
    (49, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', ' ਦੇ ਬਰਾਬਰ ਹਨ। Reno Stars ਨੇ 2020 ਤੋਂ Burnaby ਵਿੱਚ 25+ ਬਾਥਰੂਮ', ' ਦੇ ਬਰਾਬਰ ਹਨ। Reno Stars ਨੇ 2021 ਤੋਂ Burnaby ਵਿੱਚ 25+ ਬਾਥਰੂਮ', NULL, NULL, 1, 1),
    (50, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', 'ation sa Burnaby mula noong 2020. ### Gaano katagal ang bany', 'ation sa Burnaby mula noong 2021. ### Gaano katagal ang bany', NULL, NULL, 1, 1),
    (51, 'G5', 'burnaby-bathroom-renovation-guide-2026', '*', 'x', 'òng tắm ở Burnaby kể từ năm 2020. ### Việc cải tạo phòng tắm', 'òng tắm ở Burnaby kể từ năm 2021. ### Việc cải tạo phòng tắm', NULL, NULL, 1, 1),
    (52, 'G7-lighting', 'kitchen-lighting-design-vancouver-2026', '*', 'x', 'ts in Metro Vancouver since 2018. Every renovation starts wi', 'ts in Metro Vancouver since 2021. Every renovation starts wi', NULL, NULL, 10, 1),
    (53, 'G7-lighting', 'kitchen-lighting-design-vancouver-2026', '*', 'x', '自 2018 年以来，Reno Stars 一直在 Metro Va', '自 2021 年以来，Reno Stars 一直在 Metro Va', NULL, NULL, 1, 1),
    (54, 'G7-lighting', 'kitchen-lighting-design-vancouver-2026', '*', 'x', 'as en Metro Vancouver desde 2018. Cada renovación comienza c', 'as en Metro Vancouver desde 2021. Cada renovación comienza c', NULL, NULL, 1, 1),
    (55, 'G7-lighting', 'kitchen-lighting-design-vancouver-2026', '*', 'x', 'Reno Stars 2018 से Metro Vancouver में रसोई', 'Reno Stars 2021 से Metro Vancouver में रसोई', NULL, NULL, 1, 1),
    (56, 'G7-lighting', 'kitchen-lighting-design-vancouver-2026', '*', 'x', 'Reno Stars은 2018년부터 메트로 밴쿠버에서 주방 조명 레이아웃을 계획', 'Reno Stars은 2021년부터 메트로 밴쿠버에서 주방 조명 레이아웃을 계획', NULL, NULL, 1, 1),
    (57, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'ing Greater Vancouver since 2019. Every project comes with a', 'ing Greater Vancouver since 2021. Every project comes with a', NULL, NULL, 1, 1),
    (58, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'eno Stars，我们是一家获得BC许可的装修公司，自2019年起为大Vancouver提供服务。每个项目均享有3年工', 'eno Stars，我们是一家获得BC许可的装修公司，自2021年起为大Vancouver提供服务。每个项目均享有3年工', NULL, NULL, 1, 1),
    (59, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'دينة فانكوفر الكبرى منذ عام 2019. يأتي كل مشروع مع ضمان صنعة', 'دينة فانكوفر الكبرى منذ عام 2021. يأتي كل مشروع مع ضمان صنعة', NULL, NULL, 1, 1),
    (60, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'politana de Vancouver desde 2019. Cada proyecto viene con un', 'politana de Vancouver desde 2021. Cada proyecto viene con un', NULL, NULL, 1, 1),
    (61, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'رای مجوز BC هستیم که از سال ۲۰۱۹ به ونکوور بزرگ خدمات می‌دهی', 'رای مجوز BC هستیم که از سال ۲۰۲۱ به ونکوور بزرگ خدمات می‌دهی', NULL, NULL, 1, 1),
    (62, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 't le Grand Vancouver depuis 2019. Chaque projet est accompag', 't le Grand Vancouver depuis 2021. Chaque projet est accompag', NULL, NULL, 1, 1),
    (63, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', '<p>Reno Stars पर, हम 2019 से ग्रेटर Vancouver में सेव', '<p>Reno Stars पर, हम 2021 से ग्रेटर Vancouver में सेव', NULL, NULL, 1, 1),
    (64, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', '<p>Reno Stars は、2019 年からグレーター バンクーバーでサービスを提供するブリ', '<p>Reno Stars は、2021 年からグレーター バンクーバーでサービスを提供するブリ', NULL, NULL, 1, 1),
    (65, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', '<p>Reno Stars에서 저희&#39;는 2019년부터 광역 밴쿠버에 서비스를 제공하고 있는 BC ', '<p>Reno Stars에서 저희&#39;는 2021년부터 광역 밴쿠버에 서비스를 제공하고 있는 BC ', NULL, NULL, 1, 1),
    (66, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', '<p>Reno Stars ''ਤੇ, ਅਸੀਂ 2019 ਤੋਂ ਗ੍ਰੇਟਰ Vancouver ਦੀ ਸੇਵ', '<p>Reno Stars ''ਤੇ, ਅਸੀਂ 2021 ਤੋਂ ਗ੍ਰੇਟਰ Vancouver ਦੀ ਸੇਵ', NULL, NULL, 1, 1),
    (67, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'живающей Большой Ванкувер с 2019 года. На каждый проект пред', 'живающей Большой Ванкувер с 2021 года. На каждый проект пред', NULL, NULL, 1, 1),
    (68, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'reater Vancouver mula noong 2019. Bawat proyekto ay may kasa', 'reater Vancouver mula noong 2021. Bawat proyekto ay may kasa', NULL, NULL, 1, 1),
    (69, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'Greater Vancouver kể từ năm 2019. Mỗi dự án đều được bảo hàn', 'Greater Vancouver kể từ năm 2021. Mỗi dự án đều được bảo hàn', NULL, NULL, 1, 1),
    (70, 'G7-choose', 'how-to-choose-renovation-contractor-vancouver', '*', 'x', 'ars，我們&#39;是一家獲得BC省許可的裝修公司，自2019年起為大溫哥華地區提供服務。每個項目均享有3年工藝保固。', 'ars，我們&#39;是一家獲得BC省許可的裝修公司，自2021年起為大溫哥華地區提供服務。每個項目均享有3年工藝保固。', NULL, NULL, 1, 1)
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

  RAISE NOTICE '2026-12-08-fact-fixes-2-blog-local.sql: % field update(s) on % row(s); all guards passed', touched, coalesce(array_length(r_slug, 1), 0);
END $$;
