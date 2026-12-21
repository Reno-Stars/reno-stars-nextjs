import { describe, it, expect, vi } from 'vitest';

// J2 (Ryan-approved 2026-12-21): /llms.txt carries no prices or price ranges.
// Facts that look numeric but are not prices must stay.

vi.mock('@/lib/db/queries', () => ({
  getCompanyFromDb: async () => ({ address: '', phone: '', email: '' }),
  getServiceAreasFromDb: async () => [
    { slug: 'vancouver', name: { en: 'Vancouver' } },
    { slug: 'richmond', name: { en: 'Richmond' } },
  ],
  getSocialLinksFromDb: async () => [],
}));
vi.mock('@/lib/google-reviews', () => ({
  getGoogleReviews: async () => ({ rating: 5, userRatingCount: 0 }),
}));

async function renderLlms(): Promise<string> {
  const { GET } = await import('@/app/llms.txt/route');
  const res = await GET();
  expect(res.status).toBe(200);
  return res.text();
}

describe('/llms.txt without prices (J2)', () => {
  it('has no dollar amounts or K-shorthand price figures, except the $5M CGL', async () => {
    const body = await renderLlms();
    const withoutCgl = body.replaceAll('$5M', '');
    expect(withoutCgl).not.toMatch(/\$\s?\d/);
    expect(withoutCgl).not.toMatch(/\b\d+(\.\d+)?K\b/);
    expect(withoutCgl).not.toMatch(/\d{1,3},\d{3}/);
  });

  it('keeps the non-price facts', async () => {
    const body = await renderLlms();
    expect(body).toContain('$5M CGL');
    expect(body).toContain('founded in 2021');
    expect(body).toContain('Projects Completed: 900+');
    expect(body).toMatch(/up to a 3-year warranty/);
    expect(body).toContain('- Kitchen Renovation\n');
    expect(body).toContain('/en/guides/kitchen-renovation-cost-vancouver/');
  });

  it('cuts only the figures: FAQ answers keep their original wording, no added guide pointers', async () => {
    const body = await renderLlms();
    expect(body).not.toContain('See the ');
    expect(body).toContain('A 3-piece basic refresh. A 4-piece mid-range with tiled shower. A 5-piece master with curbless shower and double vanity. Includes Schluter waterproofing');
    expect(body).toContain('Basic refresh, mid-range, and full custom. Pricing varies by cabinetry');
    expect(body).toContain('A cosmetic refresh (paint, flooring, hardware). Mid-scope (kitchen + baths + flooring). Full structural with kitchen, bathrooms, and layout changes.');
  });
});
