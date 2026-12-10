import { describe, it, expect } from 'vitest';
import {
  pickComboProjects,
  pickServiceCityProjects,
  isCommercialProject,
  TEST_A_LEGACY_FALLBACK_COMBOS,
} from '@/lib/seo/combo-content';
import { TEST_A_KEYS } from '@/lib/seo/test-a';
import type { LocalizedProject, ServiceType } from '@/lib/types';

/**
 * Service×city "Recent Work" fallback (2026-12-08, Ryan 21:39 / Captain 22:12):
 * when nothing matches the page's service, show only THIS city's RESIDENTIAL
 * projects — never commercial, never another city's. The 14 SEO Test A pages
 * keep the old selection until Test A ends (2027-02-04).
 */
const mk = (slug: string, city: string, service: string | undefined, featured = false): LocalizedProject =>
  ({ slug, location_city: city, service_type: service, featured } as unknown as LocalizedProject);

// Shaped like the local snapshot: newest first (the page pool is ordered by
// created_at desc), commercial rows featured exactly where they are in the data.
const POOL: LocalizedProject[] = [
  mk('dental-clinic-renovation-burnaby', 'Burnaby', 'commercial', true),
  mk('vancouver-wfh-glass-partition-office-conversion', 'Vancouver', 'whole-house', true),
  mk('returning-customer-kitchen-renovation-richmond-white-shaker', 'Richmond', 'kitchen', true),
  mk('vancouver-skin-lab-commercial-renovation', 'Vancouver', 'commercial', true),
  mk('vancouver-house-renovation-kitchen-and-bathrooms', 'Vancouver', 'whole-house'),
  mk('townhouse-kitchen-renovation-burnaby', 'Burnaby', 'kitchen'),
  mk('toystore-renovation-metrotown-burnaby', 'Burnaby', 'commercial'),
  mk('two-bathroom-renovation-burnaby-3', 'Burnaby', 'bathroom'),
  mk('commercial-warehouse-burnaby', 'Burnaby', 'commercial'),
  mk('minimalist-kitchen-renovation-richmond', 'Richmond', 'kitchen'),
  mk('hallway-bathroom-renovation-richmond', 'Richmond', undefined), // service_type NULL in the data
  mk('modern-kitchen-renovation-langley', 'Langley', 'kitchen'),
  mk('three-bathroom-renovation-delta', 'Delta', 'bathroom'),
  mk('north-vancouver-bathroom-renovation-herringbone-tile', 'North Vancouver', 'bathroom'),
  mk('white-rock-skin-clinic', 'White Rock', 'commercial', true), // a city whose ONLY project is commercial
];
const CITY: Record<string, string> = {
  burnaby: 'Burnaby', vancouver: 'Vancouver', richmond: 'Richmond', langley: 'Langley', delta: 'Delta',
  'north-vancouver': 'North Vancouver', 'port-moody': 'Port Moody', 'port-coquitlam': 'Port Coquitlam',
  'white-rock': 'White Rock', coquitlam: 'Coquitlam', surrey: 'Surrey',
};
const pick = (service: string, city: string) =>
  pickServiceCityProjects(POOL, CITY[city], city, service as ServiceType);
const slugs = (r: { projects: LocalizedProject[] }) => r.projects.map((p) => p.slug);

describe('pickServiceCityProjects — fallback excludes commercial projects', () => {
  it('Burnaby basement: same-city residential only, the dental clinic is gone', () => {
    const r = pickServiceCityProjects(POOL, 'Burnaby', 'burnaby-not-test-a', 'poly-b-replacement' as ServiceType);
    expect(r.relation).toBe('same-city');
    expect(slugs(r)).toEqual(['townhouse-kitchen-renovation-burnaby', 'two-bathroom-renovation-burnaby-3']);
    expect(r.projects.some(isCommercialProject)).toBe(false);
  });

  it('Vancouver: Skin Lab is excluded, residential Vancouver work stays', () => {
    const r = pick('realtor', 'vancouver');
    expect(r.relation).toBe('same-city');
    expect(slugs(r)).toEqual([
      'vancouver-wfh-glass-partition-office-conversion',
      'vancouver-house-renovation-kitchen-and-bathrooms',
    ]);
  });

  it('a project with no service_type counts as residential', () => {
    const r = pick('accessible-bathroom', 'richmond');
    expect(slugs(r)).toContain('hallway-bathroom-renovation-richmond');
  });

  it.each(['accessible-bathroom', 'basement', 'cabinet', 'critical-load-panel', 'heat-pump-hvac', 'poly-b-replacement', 'realtor'])(
    '%s × every city: no commercial project in any non-Test-A fallback',
    (service) => {
      for (const city of Object.keys(CITY)) {
        if (TEST_A_LEGACY_FALLBACK_COMBOS.has(`${service}/${city}`)) continue;
        const r = pick(service, city);
        if (r.relation === 'same-city' || r.relation === 'none') {
          expect(r.projects.some(isCommercialProject), `${service}/${city}`).toBe(false);
        }
      }
    },
  );
});

describe('pickServiceCityProjects — no residential project in the city', () => {
  it('city whose only project is commercial → none (no commercial, no other city)', () => {
    const r = pick('realtor', 'white-rock');
    expect(r).toEqual({ projects: [], relation: 'none' });
  });

  it('city with no project at all → none; the old any-city featured tier is gone', () => {
    const r = pick('realtor', 'port-moody');
    expect(r).toEqual({ projects: [], relation: 'none' });
    // the old selection filled this page with other cities' work, incl. a commercial one
    expect(pickComboProjects(POOL, 'Port Moody', 'realtor' as ServiceType).relation).toBe('featured');
  });
});

describe('pickServiceCityProjects — never another city in the fallback', () => {
  it.each(Object.keys(CITY))('%s: every fallback project is in the page city', (city) => {
    for (const service of ['basement', 'cabinet', 'realtor', 'poly-b-replacement', 'heat-pump-hvac']) {
      if (TEST_A_LEGACY_FALLBACK_COMBOS.has(`${service}/${city}`)) continue;
      const r = pick(service, city);
      expect(['exact', 'same-service', 'same-city', 'none']).toContain(r.relation);
      if (r.relation === 'same-city') {
        expect(r.projects.every((p) => p.location_city === CITY[city]), `${service}/${city}`).toBe(true);
      }
    }
  });
});

describe('pickServiceCityProjects — service-matched tiers unchanged', () => {
  it('exact and same-service results equal the old selection', () => {
    for (const service of ['kitchen', 'bathroom', 'whole-house']) {
      for (const city of Object.keys(CITY)) {
        if (TEST_A_LEGACY_FALLBACK_COMBOS.has(`${service}/${city}`)) continue;
        const old = pickComboProjects(POOL, CITY[city], service as ServiceType);
        expect(['exact', 'same-service']).toContain(old.relation);
        expect(pick(service, city), `${service}/${city}`).toEqual(old);
      }
    }
  });

  it('commercial service page still shows commercial projects (its service matches)', () => {
    expect(slugs(pick('commercial', 'burnaby'))).toEqual([
      'dental-clinic-renovation-burnaby', 'toystore-renovation-metrotown-burnaby', 'commercial-warehouse-burnaby',
    ]);
    expect(pick('commercial', 'vancouver')).toEqual(pickComboProjects(POOL, 'Vancouver', 'commercial' as ServiceType));
  });
});

describe('Test A exemption (remove after Test A ends 2027-02-04)', () => {
  it('lists exactly the 14 Test A pages', () => {
    const fromTestA = TEST_A_KEYS.map((k) => k.replace(/^en\/services\//, '')).sort();
    expect([...TEST_A_LEGACY_FALLBACK_COMBOS].sort()).toEqual(fromTestA);
    expect(TEST_A_LEGACY_FALLBACK_COMBOS.size).toBe(14);
  });

  it.each([...TEST_A_LEGACY_FALLBACK_COMBOS])('%s: output identical to the old selection', (key) => {
    const [service, city] = key.split('/');
    const old = pickComboProjects(POOL, CITY[city], service as ServiceType);
    expect(pick(service, city)).toEqual(old);
    // the same holds with an empty pool and with a pool limit other than the default
    expect(pickServiceCityProjects([], CITY[city], city, service as ServiceType)).toEqual(
      pickComboProjects([], CITY[city], service as ServiceType),
    );
    expect(pickServiceCityProjects(POOL, CITY[city], city, service as ServiceType, 2)).toEqual(
      pickComboProjects(POOL, CITY[city], service as ServiceType, 2),
    );
  });

  it('the exemption is what keeps the old commercial/cross-city cards on 4 Test A pages', () => {
    // basement/burnaby still shows the dental clinic; port-moody pages still use other cities' work.
    expect(slugs(pick('basement', 'burnaby'))).toContain('dental-clinic-renovation-burnaby');
    expect(pick('heat-pump-hvac', 'port-moody').relation).toBe('featured');
  });
});

describe('pickServiceCityProjects — same-service tier (Captain 2026-12-08 22:33)', () => {
  it('non-commercial page: same-service tier stays city-agnostic and has no commercial project', () => {
    for (const service of ['kitchen', 'bathroom', 'whole-house']) {
      for (const city of ['surrey', 'coquitlam', 'port-moody', 'port-coquitlam']) {
        const r = pick(service, city);
        expect(r.relation, `${service}/${city}`).toBe('same-service');
        expect(r.projects.some(isCommercialProject), `${service}/${city}`).toBe(false);
        expect(r.projects.every((p) => p.service_type === service)).toBe(true);
      }
    }
    // other cities' work is still allowed on this tier
    expect(pick('kitchen', 'surrey').projects.some((p) => p.location_city !== 'Surrey')).toBe(true);
  });

  it('commercial page: same-service tier still shows commercial projects from other cities', () => {
    const r = pick('commercial', 'surrey');
    expect(r.relation).toBe('same-service');
    expect(r.projects.length).toBe(3);
    expect(r.projects.every(isCommercialProject)).toBe(true);
    expect(r).toEqual(pickComboProjects(POOL, 'Surrey', 'commercial' as ServiceType));
  });
});
