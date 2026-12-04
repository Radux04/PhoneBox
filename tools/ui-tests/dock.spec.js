// The Dock widget: one button per open app, a dot under the one in front, and a tap asks the computer to show it.
const { test, expect } = require('@playwright/test');

test('the Dock shows the open apps and brings one forward', async ({ page }) => {
  // the demo replaces window.fetch, so the dock's requests never reach page.route: answer them before the demo does
  await page.addInitScript(() => {
    const native = window.fetch;
    let demo = null, front = 'a.one';
    window.__opened = [];
    const json = (body) => new Response(JSON.stringify(body), { headers: { 'Content-Type': 'application/json' } });
    const dock = async (input, init) => {
      const url = new URL(typeof input === 'string' ? input : input.url, location.href);
      const path = url.pathname.slice(Math.max(0, url.pathname.indexOf('/api/')));
      if (path === '/api/dock/icon') return new Response('<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"/>', { headers: { 'Content-Type': 'image/svg+xml' } });
      if (path === '/api/dock/open') { front = url.searchParams.get('id'); window.__opened.push(front); return json({ ok: true }); }
      if (path === '/api/dock') return json({ apps: ['one', 'two'].map((n) => ({ id: 'a.' + n, name: n, active: front === 'a.' + n, hidden: false })) });
      return demo(input, init);
    };
    Object.defineProperty(window, 'fetch', { configurable: true, get: () => (demo ? dock : native), set: (f) => { demo = f; } });
  });
  await page.addInitScript(() => localStorage.setItem('pb-demo-config', JSON.stringify({
    night: { enabled: false }, rules: [], shortcuts: [],
    pages: [{ id: 'p', title: 'P', widgets: [{ id: 'd', type: 'dock', x: 0, y: 0, w: 12, h: 1, options: {} }] }],
  })));
  await page.goto('/panel/');
  const apps = page.locator('[data-id="p"] .dock-app');
  await expect(apps).toHaveCount(2);
  await expect(apps.nth(0)).toHaveClass(/\bon\b/);
  await apps.nth(1).click();
  await expect(apps.nth(1)).toHaveClass(/\bon\b/);
  expect(await page.evaluate(() => window.__opened)).toEqual(['a.two']);
});
