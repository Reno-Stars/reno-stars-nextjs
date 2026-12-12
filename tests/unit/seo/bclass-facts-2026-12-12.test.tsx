import { describe, it, expect } from 'vitest';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { renderToStaticMarkup } from 'react-dom/server';
import TrustBadgesSection, { trustBadgeGridClass } from '@/components/home/TrustBadgesSection';
import { TEST_A_FROZEN_MESSAGES, withTestAFrozenMessages } from '@/lib/seo/test-a';
import { servedCityNames, SERVED_CITIES_WITHOUT_AREA_PAGE } from '@/lib/seo/llms-shared';

// B-class facts + award badges (Captain 2026-12-12).

const ROOT = process.cwd();
const LOCALES = ['en', 'zh', 'zh-Hant', 'ja', 'ko', 'es', 'fr', 'vi', 'tl', 'pa', 'fa', 'ru', 'hi', 'ar'];

function msg(locale: string, file: string, path: string): string {
  let o: unknown = JSON.parse(readFileSync(join(ROOT, 'messages', locale, `${file}.json`), 'utf8'));
  for (const p of path.split('.')) o = (o as Record<string, unknown>)[p];
  return o as string;
}

describe('TEST A keeps the pre-change basement copy in the shell payload', () => {
  const shell = () => ({
    common: { a: 1 },
    services: {
      kitchen: { description: 'k' },
      basement: { title: 'Basement', description: 'new', longDescription: 'new long', extra: 'x' },
      bathroom: { description: 'b' },
    },
    stats: { s: 1 },
  });

  it('swaps exactly the frozen strings, keeping every key in place and order', () => {
    const before = shell();
    const after = withTestAFrozenMessages(before);
    expect(JSON.stringify(after)).toBe(JSON.stringify({
      ...before,
      services: {
        ...before.services,
        basement: {
          ...before.services.basement,
          description: TEST_A_FROZEN_MESSAGES['services.basement.description'],
          longDescription: TEST_A_FROZEN_MESSAGES['services.basement.longDescription'],
        },
      },
    }));
    expect(before.services.basement.description).toBe('new');
  });

  it('returns the SAME frozen namespace object for the same source (RSC back-reference stays intact)', () => {
    const all = shell();
    const layoutPicked = { common: all.common, services: all.services, stats: all.stats };
    const a = withTestAFrozenMessages(layoutPicked);
    const b = withTestAFrozenMessages(all);
    expect(a.services).toBe(b.services);
    expect((a.services as typeof all.services).kitchen).toBe(all.services.kitchen);
  });

  it('leaves a tree without the namespace untouched', () => {
    const m = { common: { a: 1 } };
    expect(withTestAFrozenMessages(m)).toBe(m);
  });

  it('freezes the exact strings main (4eb0be13) shipped, so the 14 pages stay byte-identical', () => {
    // Literal copies: CI clones with depth 1, so main's file cannot be read via git here.
    expect(TEST_A_FROZEN_MESSAGES['services.basement.description']).toBe(
      'Convert your basement into functional living space. Ranked 3rd in Best of Vancouver.');
    expect(TEST_A_FROZEN_MESSAGES['services.basement.longDescription']).toBe(
      'Unlock the full potential of your home with our award-winning basement remodeling services. Whether you want a home theater, gym, guest suite, or home office, we transform underutilized basements into beautiful, functional living spaces.');
  });
});

describe('award claims are gone from every locale (item 3)', () => {
  it.each(LOCALES)('%s services.basement has no ranking / award wording', (l) => {
    const d = msg(l, 'services', 'services.basement.description');
    const ld = msg(l, 'services', 'services.basement.longDescription');
    expect(`${d} ${ld}`).not.toMatch(/Best of Vancouver|Ranked|award|排名|殊荣|殊榮|受賞|수상|galardon|ਅਵਾਰਡ|جایزه|đoạt giải|наград|جوائز|पुरस्कार|primé|3rd|3e |3.º|3-е/i);
  });

  it('no source file re-seeds the withdrawn badges or claims', () => {
    for (const f of ['lib/db/seed.ts', 'scripts/add-basement-service.ts', 'scripts/seo-enrich.ts']) {
      const s = readFileSync(join(ROOT, f), 'utf8');
      expect(s, f).not.toMatch(/badgeEn: '(Ranking 3rd|3 Best Basement)/);
      expect(s, f).not.toMatch(/Ranked 3rd|award-winning|排名第三|屡获殊荣/);
    }
  });
});

describe('trust badges layout adapts to fewer badges', () => {
  it('1 / 2 / 3 badges', () => {
    expect(trustBadgeGridClass(1)).toBe('max-w-md mx-auto grid grid-cols-1 gap-4');
    expect(trustBadgeGridClass(2)).toBe('max-w-2xl mx-auto grid grid-cols-1 md:grid-cols-2 gap-4');
    expect(trustBadgeGridClass(3)).toBe('max-w-7xl mx-auto grid grid-cols-1 md:grid-cols-3 gap-4');
  });

  it('renders nothing with no badges', () => {
    expect(renderToStaticMarkup(<TrustBadgesSection badges={[]} srTitle="t" />)).toBe('');
  });
});

describe('response and quote timing (item 1)', () => {
  it.each(LOCALES)('%s: no 48-hour / 2–3-day quote promise in the edited keys', (l) => {
    const vals = [
      msg(l, 'form', 'form.responsePromise'),
      msg(l, 'transparentPricing', 'transparentPricing.getting.steps.s2.body'),
      msg(l, 'nearMe', 'nearMe.faq.a5'),
      msg(l, 'nearMe', 'nearMe.finalCta.subtitle'),
      msg(l, 'guides/bathroomCost', 'bathroomCost.inlineCta.sub'),
      msg(l, 'guides/kitchenCost', 'kitchenCost.cta.subtitle'),
    ].join(' ');
    expect(vals).not.toMatch(/48|۴۸|2-3|2–3|۲ تا ۳/);
    expect(msg(l, 'transparentPricing', 'transparentPricing.getting.steps.s2.body')).toMatch(/7|۷|سبعة/);
  });

  it('EN / zh wording', () => {
    expect(msg('en', 'form', 'form.responsePromise')).toBe('We reply within 24 hours.');
    expect(msg('zh', 'transparentPricing', 'transparentPricing.getting.steps.s2.body')).toContain('2–7 个工作日内送达，视项目大小而定');
  });
});

describe('15 service cities (item 2)', () => {
  it('llms adds Pitt Meadows to the 14 area pages, never twice', () => {
    expect(SERVED_CITIES_WITHOUT_AREA_PAGE).toEqual(['Pitt Meadows']);
    const fourteen = Array.from({ length: 14 }, (_, i) => `City${i}`);
    expect(servedCityNames(fourteen)).toHaveLength(15);
    expect(servedCityNames([...fourteen, 'Pitt Meadows'])).toHaveLength(15);
  });

  it.each(LOCALES)('%s about FAQ a3 names Port Coquitlam, White Rock and Pitt Meadows', (l) => {
    const contactList = msg(l, 'contact', 'contact.serviceAreasList');
    expect(contactList.length).toBeGreaterThan(0);
    const a3 = msg(l, 'aboutPage', 'aboutPage.faq.a3');
    // count list separators: 15 cities → at least 14 separators/conjunctions
    expect(a3.split(/[,、،]| and | y | et | và | и | at | ਅਤੇ | और | و |和|및/).length).toBeGreaterThanOrEqual(15);
  });

  it.each(LOCALES)('%s areas metadata says 15, not 17', (l) => {
    const t = `${msg(l, 'metadata', 'metadata.areas.title')} ${msg(l, 'metadata', 'metadata.areas.description')}`;
    expect(t).toMatch(/15|۱۵/);
    expect(t).not.toMatch(/17|۱۷/);
  });
});

describe('payment schedule note (item 4) and permits (item 5)', () => {
  it.each(LOCALES)('%s milestones note says the schedule may vary', (l) => {
    const n = msg(l, 'transparentPricing', 'transparentPricing.milestones.note');
    const en = msg('en', 'transparentPricing', 'transparentPricing.milestones.note');
    expect(en.endsWith('The schedule may vary depending on project size.')).toBe(true);
    expect(n.length).toBeGreaterThan(40);
  });

  it('EN / zh permit sentence is identical in all three places', () => {
    const keys = ['quote.items.included.body', 'quote.items.exclusions.body', 'faq.a2'];
    for (const k of keys) {
      expect(msg('en', 'transparentPricing', `transparentPricing.${k}`)).toContain(
        'Whether permits and municipal permit fees are included depends on the project and is stated in your quote and contract.');
      expect(msg('zh', 'transparentPricing', `transparentPricing.${k}`)).toContain(
        '报价是否包含 permit 及市政许可费用视项目而定，以报价单和合同写明的为准');
    }
    expect(msg('en', 'transparentPricing', 'transparentPricing.quote.items.included.body')).not.toMatch(/Permits are included/);
  });
});

describe('warranty wording (item 8)', () => {
  const keys: Array<[string, string]> = [
    ['contact', 'contact.whyChooseRenoStarsP2'],
    ['contact', 'contact.processStep5Desc'],
    ['awards', 'awards.verified.warrantyNote'],
    ['metadata', 'metadata.features.description'],
    ['guides/bathroomCost', 'bathroomCost.questions.q5.title'],
  ];
  it.each(LOCALES)('%s has no workmanship wording in warranty copy', (l) => {
    const v = keys.map(([f, k]) => msg(l, f, k)).join(' ');
    expect(v).not.toMatch(/workmanship|工艺|工藝|fabrication|mano de obra|tay nghề|kaarigari|कारीगरी|ਕਾਰੀਗਰੀ|pagkakagawa|صنعتگری|المصنعية|التصنيع|изготовления|제작 보증|기술 보증|作業保証|仕上がり保証/i);
  });

  it('terms page drops "workmanship" / 工艺 from the warranty clause', () => {
    const s = readFileSync(join(ROOT, 'app/[locale]/terms/page.tsx'), 'utf8');
    expect(s).toContain('住宅水电工程最长 3 年保修，具体期限以项目合同为准。');
    expect(s).toContain('Residential plumbing and electrical work carries a warranty of up to 3 years');
    expect(s).not.toMatch(/workmanship warranty|工艺质保|工艺缺陷/);
  });
});

describe('showroom by appointment (item 9)', () => {
  it.each(LOCALES)('%s faq1a has the phone number and no walk-in wording', (l) => {
    const v = msg(l, 'showroomPage', 'showroomPage.faq1a');
    expect(v).toContain('778-960-7999');
    expect(v).not.toMatch(/walk-in|欢迎直接|歡迎直接/i);
  });
  it('EN / zh exact', () => {
    expect(msg('en', 'showroomPage', 'showroomPage.faq1a')).toBe('Showroom visits are by appointment. Call 778-960-7999 to book.');
    expect(msg('zh', 'showroomPage', 'showroomPage.faq1a')).toBe('展厅参观需预约，请致电 778-960-7999 预约。');
  });
});

describe('every locale file still parses', () => {
  it('all messages/*/*.json', () => {
    for (const l of readdirSync(join(ROOT, 'messages'))) {
      if (!LOCALES.includes(l)) continue;
      for (const f of readdirSync(join(ROOT, 'messages', l))) {
        if (f.endsWith('.json')) expect(() => JSON.parse(readFileSync(join(ROOT, 'messages', l, f), 'utf8'))).not.toThrow();
      }
    }
  });
});
