/**
 * Request header carrying the request pathname from proxy.ts to server
 * components (the [locale] layout cannot see the path otherwise). proxy.ts
 * ALWAYS overwrites it, so a client-sent value never reaches the app.
 * Kept in its own tiny module so the proxy bundle does not pull in page data.
 */
export const PATHNAME_HEADER = 'x-reno-pathname';
