// Runs the REAL proxy (with the real next-intl middleware) on a few requests and
// prints, as JSON, the request headers Next would forward to the app.
//
// Executed by tests/unit/seo/fact-fixes-batch2.test.tsx through `tsx`: inside
// vitest, next-intl's ESM build cannot resolve its bare `next/server` import, which
// is why the other proxy tests mock next-intl — and a mock cannot show what the
// real middleware forwards. tsx resolves it, so this checks the real path.
import { NextRequest } from 'next/server.js';

const { default: proxy } = await import(new URL('../../proxy.ts', import.meta.url).href);

const cases: Array<{ path: string; forged?: string }> = JSON.parse(process.argv[2] ?? '[]');
const out = cases.map(({ path, forged }) => {
  const req = new NextRequest(`https://www.reno-stars.com${path}`, {
    headers: forged ? { 'x-reno-pathname': forged } : {},
  });
  const res = proxy(req);
  const override = (res.headers.get('x-middleware-override-headers') ?? '').split(',').filter(Boolean);
  return {
    path,
    forged: forged ?? null,
    status: res.status,
    override,
    forwarded: res.headers.get('x-middleware-request-x-reno-pathname'),
  };
});
process.stdout.write(JSON.stringify(out));
