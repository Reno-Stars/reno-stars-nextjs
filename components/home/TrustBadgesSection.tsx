import { Award } from 'lucide-react';
import { GOLD, SURFACE_ALT, CARD, TEXT, neu } from '@/lib/theme';

interface TrustBadgesSectionProps {
  badges: string[];
  srTitle: string;
}

/**
 * Grid for the badge count. The row was built for three badges; with fewer, a
 * 3-column grid leaves the badges stranded on the left of a 7xl row. Only
 * classes already in the stylesheet are used (CSS is inlined into every page,
 * so a new utility would change the SEO TEST A pages' bytes).
 */
export function trustBadgeGridClass(count: number): string {
  if (count === 1) return 'max-w-md mx-auto grid grid-cols-1 gap-4';
  if (count === 2) return 'max-w-2xl mx-auto grid grid-cols-1 md:grid-cols-2 gap-4';
  return 'max-w-7xl mx-auto grid grid-cols-1 md:grid-cols-3 gap-4';
}

export default function TrustBadgesSection({ badges, srTitle }: TrustBadgesSectionProps) {
  if (badges.length === 0) return null;
  return (
    <section aria-labelledby="trust-badges-title" className="py-8 px-4 sm:px-6 lg:px-8" style={{ backgroundColor: SURFACE_ALT }}>
      <h2 id="trust-badges-title" className="sr-only">{srTitle}</h2>
      <div className={trustBadgeGridClass(badges.length)}>
        {badges.map((badge) => (
          <div key={badge} className="rounded-xl p-4 flex items-center gap-3" style={{ boxShadow: neu(4), backgroundColor: CARD }}>
            <Award className="w-6 h-6 shrink-0" style={{ color: GOLD }} />
            <span className="text-base font-bold" style={{ color: TEXT }}>{badge}</span>
          </div>
        ))}
      </div>
    </section>
  );
}
