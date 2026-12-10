import { describe, it, expect, vi, beforeEach } from 'vitest';

const { create } = vi.hoisted(() => ({ create: vi.fn() }));

vi.mock('@/lib/ai/openai', async (importOriginal) => {
  const actual = await importOriginal<typeof import('@/lib/ai/openai')>();
  return { ...actual, getOpenAIClient: () => ({ chat: { completions: { create } } }) };
});

import {
  optimizeProjectDescription,
  optimizeSiteDescription,
  NO_PO_IN_PUBLIC_TEXT_RULE,
} from '@/lib/ai/content-optimizer';

const reply = (obj: unknown) => ({ choices: [{ message: { content: JSON.stringify(obj) }, finish_reason: 'stop' }] });

/** What the model returned in production for "26-76 Bathroom.zip". */
const leakedProject = {
  detectedLanguage: 'en',
  serviceType: 'bathroom',
  slug: 'bathroom-renovation-26-76',
  titleEn: 'Bathroom Renovation Project 26-76',
  titleZh: '浴室翻新项目 26-76',
  poNumber: '26-76',
  descriptionEn: 'Bathroom renovation project 26-76 with new tile.',
  descriptionZh: '浴室翻新项目 26-76，全新瓷砖。',
  challengeEn: 'Project 26-76 had a small footprint.',
  challengeZh: '26-76 项目空间小。',
  solutionEn: 'We used large-format tile for 26-76.',
  solutionZh: '为 26-76 使用大板砖。',
  badgeEn: 'PO 26-76',
  badgeZh: 'PO编号：26-76',
  excerptEn: 'Bathroom 26-76 refresh.',
  excerptZh: '浴室 26-76 翻新。',
  metaTitleEn: 'Bathroom Renovation 26-76 | Reno Stars',
  metaTitleZh: '浴室翻新 26-76 | Reno Stars',
  metaDescriptionEn: 'See bathroom renovation 26-76 in Burnaby.',
  metaDescriptionZh: '查看浴室翻新 26-76。',
  focusKeywordEn: 'bathroom renovation 26-76',
  focusKeywordZh: '浴室翻新 26-76',
  seoKeywordsEn: 'bathroom renovation, 26-76, burnaby',
  seoKeywordsZh: '浴室翻新, 26-76',
  selectedScopes: [],
};

beforeEach(() => {
  create.mockReset();
  vi.spyOn(console, 'warn').mockImplementation(() => {});
});

describe('prompts carry the no-PO rule', () => {
  it('project and review system prompts include the rule', async () => {
    create.mockResolvedValueOnce(reply(leakedProject)).mockResolvedValueOnce(reply({}));
    await optimizeProjectDescription('Bathroom project: Bathroom.', [], ['bathroom']);
    const systemPrompts = create.mock.calls.map((c) => c[0].messages[0].content as string);
    expect(systemPrompts[0]).toContain(NO_PO_IN_PUBLIC_TEXT_RULE);
    expect(systemPrompts[1]).toContain(NO_PO_IN_PUBLIC_TEXT_RULE);
    expect(NO_PO_IN_PUBLIC_TEXT_RULE).toMatch(/NEVER include PO numbers/);
  });

  it('site system prompt includes the rule', async () => {
    create.mockResolvedValueOnce(reply({ ...leakedProject, serviceType: undefined }));
    await optimizeSiteDescription('Whole house renovation project.');
    expect(create.mock.calls[0][0].messages[0].content).toContain(NO_PO_IN_PUBLIC_TEXT_RULE);
  });
});

describe('optimizeProjectDescription scrubs every public field', () => {
  it('production leak: title, slug, zh title, SEO and prose are PO-free; poNumber kept', async () => {
    create.mockResolvedValueOnce(reply(leakedProject)).mockResolvedValueOnce(reply({}));
    const out = await optimizeProjectDescription('Bathroom project: Bathroom.', [], ['bathroom'], {
      knownPoTokens: ['26-76'],
    });
    expect(out.titleEn).toBe('Bathroom Renovation Project');
    expect(out.titleZh).toBe('浴室翻新项目');
    expect(out.slug).toBe('bathroom-renovation-project');
    expect(out.metaTitleEn).toBe('Bathroom Renovation | Reno Stars');
    expect(out.metaTitleZh).toBe('浴室翻新 | Reno Stars');
    expect(out.seoKeywordsEn).toBe('bathroom renovation, burnaby');
    expect(out.poNumber).toBe('26-76');
    expect(JSON.stringify({ ...out, poNumber: '', corrections: [] })).not.toContain('26-76');
  });

  it('AI review overwriting slug/titles with a PO is scrubbed afterwards', async () => {
    const clean = {
      ...leakedProject,
      slug: 'bathroom-tile-refresh',
      titleEn: 'Bathroom Tile Refresh',
      titleZh: '浴室瓷砖翻新',
    };
    create
      .mockResolvedValueOnce(reply(clean))
      .mockResolvedValueOnce(
        reply({ slug: 'po-8171-bathroom-tile-refresh', titleEn: 'Bathroom Tile Refresh PO-8171', titleZh: 'PO编号：PO-8171 浴室瓷砖翻新' }),
      );
    const out = await optimizeProjectDescription('Notes: PO编号：PO-8171 bathroom', [], ['bathroom']);
    expect(out.slug).toBe('bathroom-tile-refresh');
    expect(out.titleEn).toBe('Bathroom Tile Refresh');
    expect(out.titleZh).toBe('浴室瓷砖翻新');
  });

  it('known tokens from notes are scrubbed from prose without a caller-supplied list', async () => {
    create.mockResolvedValueOnce(reply(leakedProject)).mockResolvedValueOnce(reply({}));
    const out = await optimizeProjectDescription('26-76 Bathroom\nnew tile', [], ['bathroom']);
    expect(out.descriptionEn).toBe('Bathroom renovation project with new tile.');
  });
});

describe('optimizeSiteDescription scrubs every public field', () => {
  it('site title/slug/meta are PO-free, poNumber kept', async () => {
    create.mockResolvedValueOnce(
      reply({
        ...leakedProject,
        slug: 'whole-house-26-76',
        titleEn: 'Whole House Renovation 26-76',
        titleZh: '全屋翻新 26-76',
      }),
    );
    const out = await optimizeSiteDescription('Whole house renovation project.', { knownPoTokens: ['26-76'] });
    expect(out.slug).toBe('whole-house');
    expect(out.titleEn).toBe('Whole House Renovation');
    expect(out.titleZh).toBe('全屋翻新');
    expect(out.poNumber).toBe('26-76');
    expect(JSON.stringify({ ...out, poNumber: '' })).not.toContain('26-76');
  });
});
