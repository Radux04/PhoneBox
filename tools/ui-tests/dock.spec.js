// The Dock widget: one button per open app, a dot under the one in front, and a tap asks the computer to show it.
const { test, expect } = require('@playwright/test');

test('the Dock shows the open apps and brings one forward', async ({ page }) => {
  const opened = [];
  let front = 'a.one';
  await page.route((url) => url.pathname.startsWith('/agent/api/dock') || url.pathname.startsWith('/panel/agent/api/dock'), (route) => {
    const url = new URL(route.request().url());
    if (url.pathname.endsWith('/icon')) return route.fulfill({ contentType: 'image/svg+xml', body: '<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"/>' });
    if (url.pathname.endsWith('/open')) { front = url.searchParams.get('id'); opened.push(front); return route.fulfill({ json: { ok: true } }); }
    return route.fulfill({ json: { apps: ['one', 'two'].map((n) => ({ id: 'a.' + n, name: n, active: front === 'a.' + n, hidden: false })) } });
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
  expect(opened).toEqual(['a.two']);
});
