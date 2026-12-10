/**
 * Is Reno Stars hiring right now? The ONE switch for the /careers/ page.
 *
 * OFF since 2026-12-09 — owner (Ryan) via Captain: 「我没招人的时候这个就不能上」
 * and the posted pay was never approved by him 「我压根没说过要给多少钱」.
 *
 * While false:
 *   1. `app/[locale]/careers/page.tsx` answers 404 in every locale (the
 *      branded not-found page; no JobPosting JSON-LD, no salary, no metadata).
 *   2. `lib/sitemap/config.ts` leaves /careers/ out of the sitemap.
 *   3. `components/Footer.tsx` drops the quick link — EXCEPT on the 14 SEO
 *      TEST A pages (lib/seo/test-a.ts), which must stay byte-identical until
 *      the test is read out (2027-02-04); the [locale] layout passes the
 *      hide flag only on non-TEST-A paths.
 *
 * The route, the page component, the JobPosting component and the
 * translations are all kept, so re-opening is flipping this to true — after
 * the owner has approved the role, the pay wording and the copy.
 */
export const CAREERS_OPEN = false;
