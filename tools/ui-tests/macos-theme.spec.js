// The macOS theme shows only while the connected computer is a Mac.
const { test, expect } = require('@playwright/test');

test('the macOS theme needs a Mac', async ({ page }) => {
  await page.clock.install({ time: new Date('2026-01-01T12:00:00Z') });
  await page.goto('/panel/style.css');
  await page.evaluate(() => {
    localStorage.clear();
    localStorage.setItem('pb-demo-config', JSON.stringify({
      night: { enabled: false }, rules: [], shortcuts: [], display: { language: 'en', theme: 'macos' },
      pages: [{ id: 'one', title: 'One', enabled: true, widgets: [{ id: 'l1', type: 'label', x: 0, y: 0, w: 6, h: 3, options: { text: 'hi' } }] }],
    }));
  });
  await page.goto('/panel/');
  await expect(page.locator('.w-label')).toBeVisible();
  await page.clock.pauseAt(new Date('2026-01-01T12:01:00Z'));
  const themes = await page.evaluate(async () => {
    const m = await import('/panel/main.js');
    let ts = Date.now() + 60_000;
    return ['macos', 'windows', 'linux', undefined, 'macos'].map((os) => {
      m.applyState({ ...m.D.state, os, ts: ++ts });
      return document.body.dataset.theme;
    });
  });
  expect(themes).toEqual(['macos', 'default', 'default', 'default', 'macos']);
});
