import { describe, it, expect, vi, beforeEach } from 'vitest';

const { optimizeSiteDescription, optimizeProjectDescription } = vi.hoisted(() => ({
  optimizeSiteDescription: vi.fn(),
  optimizeProjectDescription: vi.fn(),
}));

vi.mock('@/lib/ai/content-optimizer', () => ({
  optimizeSiteDescription,
  optimizeProjectDescription,
}));

import {
  generateSiteMetadata,
  generateProjectMetadata,
  fallbackSiteData,
} from '@/lib/batch/batch-processor';
import { publicFolderName } from '@/lib/batch/photo-naming';
import { detectServiceType } from '@/lib/batch/zip-parser';

const serviceTypeMap = { kitchen: { en: 'Kitchen Renovation', zh: '厨房装修' } };

beforeEach(() => {
  optimizeSiteDescription.mockReset().mockResolvedValue(null);
  optimizeProjectDescription.mockReset().mockResolvedValue({ corrections: [] });
});

describe('publicFolderName', () => {
  it('strips a leading YY-PO token', () => {
    expect(publicFolderName('26-76 Kitchen')).toBe('Kitchen');
    expect(publicFolderName('  26-A12_Main Bath ')).toBe('Main Bath');
  });

  it('leaves legacy folder names without a PO unchanged', () => {
    expect(publicFolderName('Kitchen')).toBe('Kitchen');
    expect(publicFolderName('1171-van')).toBe('1171-van');
    expect(publicFolderName('Smith House')).toBe('Smith House');
  });

  it('returns empty string for a PO-only folder name', () => {
    expect(publicFolderName('26-76')).toBe('');
  });
});

describe('PO prefix never reaches the AI prompt', () => {
  it('site prompt gets "Kitchen", not "26-76 Kitchen"', async () => {
    await generateSiteMetadata('26-76 Kitchen', null);
    const prompt = optimizeSiteDescription.mock.calls[0][0] as string;
    expect(prompt).toContain(': Kitchen.');
    expect(prompt).not.toContain('26-76');
  });

  it('site prompt omits the name entirely for a PO-only folder', async () => {
    await generateSiteMetadata('26-76', null);
    const prompt = optimizeSiteDescription.mock.calls[0][0] as string;
    expect(prompt).toBe('Whole house renovation project. This is a renovation site.');
  });

  it('project prompt gets "Kitchen", not "26-76 Kitchen"', async () => {
    await generateProjectMetadata('26-76 Kitchen', 'kitchen', null, serviceTypeMap);
    const prompt = optimizeProjectDescription.mock.calls[0][0] as string;
    expect(prompt).toContain('project: Kitchen.');
    expect(prompt).not.toContain('26-76');
  });

  it('project prompt with a PO-only folder has no folder context', async () => {
    await generateProjectMetadata('26-76', 'kitchen', null, serviceTypeMap);
    const prompt = optimizeProjectDescription.mock.calls[0][0] as string;
    expect(prompt).toMatch(/^Kitchen Renovation project\./);
    expect(prompt).not.toContain('26-76');
  });

  it('legacy folder names reach the prompt unchanged', async () => {
    await generateSiteMetadata('Smith House', null);
    await generateProjectMetadata('Main Bath', null, null, serviceTypeMap);
    expect(optimizeSiteDescription.mock.calls[0][0]).toContain(': Smith House.');
    expect(optimizeProjectDescription.mock.calls[0][0]).toContain('project: Main Bath.');
  });
});

describe('fallbackSiteData title', () => {
  it('"26-76 Kitchen" falls back to title "Kitchen"', () => {
    const data = fallbackSiteData('26-76 Kitchen');
    expect(data.titleEn).toBe('Kitchen');
    expect(data.titleZh).toBe('Kitchen');
  });

  it('PO-only folder falls back to the generic whole-house title, never empty', () => {
    const data = fallbackSiteData('26-76');
    expect(data.titleEn).toBe('Whole House Renovation');
    expect(data.titleZh).toBe('全屋装修');
  });

  it('legacy folder name is unchanged', () => {
    expect(fallbackSiteData('Smith House').titleEn).toBe('Smith House');
  });
});

describe('detectServiceType with PO-prefixed folders', () => {
  it('gives the same result as the un-prefixed name', () => {
    for (const name of ['Kitchen', 'Bathroom', 'Basement', 'Whole House']) {
      expect(detectServiceType(`26-76 ${name}`)).toBe(detectServiceType(name));
    }
    expect(detectServiceType('26-76 Kitchen')).toBe('kitchen');
  });
});
