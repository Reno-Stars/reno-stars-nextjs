import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { createElement } from 'react';
import { render, fireEvent } from '@testing-library/react';
import { trackPhoneClick } from '@/lib/analytics';
import { initDeferredAnalytics } from '@/lib/analytics-loader';
import PhoneLink from '@/components/PhoneLink';

/**
 * phone_click must never be lost on the first tap. gtag.js is deferred to the
 * first interaction (lib/analytics-loader.ts); when a click reaches
 * trackPhoneClick before that loader has run, the event has to wait in
 * window.dataLayer behind `js` + `config` — and the dial is never prevented.
 */
const GA_ID = 'G-TEST123';
const AW_ID = 'AW-456789';
const scriptSelector = 'script[src^="https://www.googletagmanager.com/gtag/js"]';
const realLocation = window.location;

/** dataLayer entries are Arguments objects; turn them into plain arrays. */
const queued = () => (window.dataLayer ?? []).map((a) => Array.from(a as ArrayLike<unknown>));

function setHost(hostname: string) {
  Object.defineProperty(window, 'location', { configurable: true, value: { ...realLocation, hostname } });
}

beforeEach(() => {
  vi.stubEnv('NEXT_PUBLIC_GA_MEASUREMENT_ID', GA_ID);
  vi.stubEnv('NEXT_PUBLIC_AW_CONVERSION_ID', AW_ID);
  setHost('www.reno-stars.com');
});
afterEach(() => {
  vi.unstubAllEnvs();
  delete window.gtag;
  delete window.dataLayer;
  document.head.querySelectorAll('script').forEach((s) => s.remove());
  Object.defineProperty(window, 'location', { configurable: true, value: realLocation });
});

describe('trackPhoneClick', () => {
  it('gtag not loaded yet: queues phone_click in window.dataLayer behind js + config, and starts gtag.js', () => {
    expect(window.gtag).toBeUndefined();
    trackPhoneClick('778-960-7999', 'sticky_combo');

    expect(document.head.querySelectorAll(scriptSelector)).toHaveLength(1);
    const q = queued();
    expect(q.map((e) => e[0])).toEqual(['js', 'config', 'config', 'event']);
    expect(q[1].slice(0, 2)).toEqual(['config', GA_ID]);
    expect(q[2]).toEqual(['config', AW_ID]);
    expect(q[3]).toEqual(['event', 'phone_click', {
      phone_number: '778-960-7999', link_location: 'sticky_combo', transport_type: 'beacon',
    }]);
    // Arguments objects, as gtag.js requires — not plain arrays.
    expect(Object.prototype.toString.call(window.dataLayer![3])).toBe('[object Arguments]');
  });

  it('gtag already loaded: sends straight through window.gtag, no second script or config', () => {
    const gtag = vi.fn();
    window.gtag = gtag;
    trackPhoneClick('778-960-7999', 'footer');

    expect(gtag).toHaveBeenCalledTimes(1);
    expect(gtag).toHaveBeenCalledWith('event', 'phone_click', {
      phone_number: '778-960-7999', link_location: 'footer', transport_type: 'beacon',
    });
    expect(document.head.querySelector(scriptSelector)).toBeNull();
    expect(window.dataLayer).toBeUndefined();
  });

  it('after the deferred loader started: one script, event queued after its config', () => {
    const cleanup = initDeferredAnalytics(GA_ID, AW_ID);
    window.dispatchEvent(new Event('pointerdown'));
    trackPhoneClick('778-960-7999', 'hero');
    cleanup();

    expect(document.head.querySelectorAll(scriptSelector)).toHaveLength(1);
    expect(queued().map((e) => e[0])).toEqual(['js', 'config', 'config', 'event']);
  });

  it('a later interaction does not load gtag.js a second time', () => {
    const cleanup = initDeferredAnalytics(GA_ID, AW_ID);
    trackPhoneClick('778-960-7999', 'hero');
    window.dispatchEvent(new Event('scroll'));
    cleanup();

    expect(document.head.querySelectorAll(scriptSelector)).toHaveLength(1);
    expect(queued().filter((e) => e[0] === 'config')).toHaveLength(2);
  });

  it('localhost and builds without a GA id stay untracked', () => {
    setHost('localhost');
    trackPhoneClick('778-960-7999', 'hero');
    expect(window.gtag).toBeUndefined();

    setHost('www.reno-stars.com');
    vi.stubEnv('NEXT_PUBLIC_GA_MEASUREMENT_ID', '');
    trackPhoneClick('778-960-7999', 'hero');
    expect(window.gtag).toBeUndefined();
    expect(document.head.querySelector(scriptSelector)).toBeNull();
  });

  it('first tap through PhoneLink: event queued and the dial is not prevented', () => {
    const allowed: boolean[] = [];
    const observe = (e: Event) => { allowed.push(!e.defaultPrevented); e.preventDefault(); };
    window.addEventListener('click', observe);
    try {
      const { getByText } = render(
        createElement(PhoneLink, { href: 'tel:+17789607999', phone: '778-960-7999', trackingLocation: 'sticky_home' }, 'Call'),
      );
      fireEvent.click(getByText('Call'));
    } finally {
      window.removeEventListener('click', observe);
    }
    expect(allowed).toEqual([true]);
    expect(queued().at(-1)).toEqual(['event', 'phone_click', {
      phone_number: '778-960-7999', link_location: 'sticky_home', transport_type: 'beacon',
    }]);
  });
});
