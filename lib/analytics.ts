/**
 * Google Analytics 4 event tracking utilities.
 *
 * Usage:
 *   import { trackEvent, trackFormSubmission, trackPhoneClick } from '@/lib/analytics';
 *
 *   // Generic event
 *   trackEvent('button_click', { button_name: 'cta_hero' });
 *
 *   // Form submission
 *   trackFormSubmission('contact', { service: 'kitchen', area: 'vancouver' });
 *
 *   // Phone click
 *   trackPhoneClick('6048889999');
 */

// Type declarations in types/gtag.d.ts

import { loadAnalyticsNow } from '@/lib/analytics-loader';

/**
 * Check if analytics should be enabled.
 * Disabled in development/localhost to avoid polluting production data.
 */
function isAnalyticsEnabled(): boolean {
  if (typeof window === 'undefined') return false;
  if (!window.gtag) return false;
  return !isLocalHost();
}

/** Skip tracking on localhost and development. */
function isLocalHost(): boolean {
  const hostname = window.location.hostname;
  return hostname === 'localhost' || hostname === '127.0.0.1';
}

/**
 * Track a custom event in GA4.
 */
export function trackEvent(
  eventName: string,
  params?: Record<string, string | number | boolean>
): void {
  if (!isAnalyticsEnabled()) return;
  try {
    window.gtag?.('event', eventName, params);
  } catch {
    // Silently ignore errors (e.g., ad blockers, CSP violations)
  }
}

/**
 * Track a form submission event.
 * Fires both 'form_submission' (custom) and 'generate_lead' (recommended GA4
 * event) so GA4 counts form fills as conversions without additional console
 * configuration. 'generate_lead' is a GA4 recommended event that surfaces in
 * the Conversions report automatically.
 */
export function trackFormSubmission(
  formName: string,
  params?: Record<string, string | number | boolean>
): void {
  trackEvent('form_submission', {
    form_name: formName,
    ...params,
  });
  // Fire generate_lead so GA4 records this as a conversion automatically.
  // Pair: 2026-06-14 SEO agent — ga4-2ac3971a4100 (0 conversions despite
  // 137 sessions / 63% engagement; form_submission was not mapped to conversion).
  trackEvent('generate_lead', {
    form_name: formName,
    ...params,
  });
}

/**
 * Track a phone number click event.
 * Also fires a Google Ads call conversion if AW conversion ID/label are set.
 *
 * Both hits use the beacon transport so they survive the dialer taking over
 * the screen. `location` (optional) says which button was tapped; the
 * `phone_number` parameter is unchanged for existing reports.
 * Render tel: links with components/PhoneLink.tsx rather than calling this
 * directly, so no click-to-call button goes untracked.
 *
 * First tap: gtag.js is deferred to the first interaction
 * (lib/analytics-loader.ts). If this click arrives before that loader has run,
 * loadAnalyticsNow() installs the `window.gtag` queue stub synchronously, so the
 * event lands in `window.dataLayer` and is sent when gtag.js loads — never
 * dropped, never delayed, the dial is never prevented.
 */
export function trackPhoneClick(phoneNumber: string, location?: string): void {
  if (typeof window !== 'undefined' && !window.gtag && !isLocalHost()) loadAnalyticsNow();
  trackEvent('phone_click', {
    phone_number: phoneNumber,
    ...(location ? { link_location: location } : {}),
    transport_type: 'beacon',
  });

  // Also fire Google Ads call conversion
  const awId = process.env.NEXT_PUBLIC_AW_CONVERSION_ID;
  const awLabel = process.env.NEXT_PUBLIC_AW_CALL_CONVERSION_LABEL;
  if (awId && awLabel && isAnalyticsEnabled()) {
    try {
      window.gtag?.('event', 'conversion', {
        send_to: `${awId}/${awLabel}`,
        transport_type: 'beacon',
      });
    } catch {
      // Silently ignore
    }
  }
}

/**
 * Track an external link click (e.g., product links, social media).
 */
export function trackExternalLinkClick(url: string, linkType?: string): void {
  trackEvent('external_link_click', {
    link_url: url,
    link_type: linkType ?? 'external',
  });
}

/**
 * Track a CTA button click.
 */
export function trackCtaClick(ctaName: string, location?: string): void {
  trackEvent('cta_click', {
    cta_name: ctaName,
    cta_location: location ?? 'unknown',
  });
}

/**
 * Track project/gallery view.
 */
export function trackProjectView(projectSlug: string, projectTitle?: string): void {
  trackEvent('project_view', {
    project_slug: projectSlug,
    project_title: projectTitle ?? '',
  });
}

/**
 * Track blog article view.
 */
export function trackBlogView(articleSlug: string, articleTitle?: string): void {
  trackEvent('blog_view', {
    article_slug: articleSlug,
    article_title: articleTitle ?? '',
  });
}
