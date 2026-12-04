// The macOS theme's music widget in the iOS app (body.apple): the buttons in the middle, the volume upright at the side and dragged up or down.
const { test, expect } = require('@playwright/test');

test('the upright volume follows the finger', async ({ page }) => {
  await page.addInitScript(() => localStorage.setItem('pb-demo-config', JSON.stringify({
    night: { enabled: false }, rules: [], shortcuts: [], display: { language: 'en', theme: 'macos' },
    pages: [{ id: 'p', title: 'P', widgets: [{ id: 'm', type: 'media', x: 0, y: 0, w: 8, h: 6, options: {} }] }],
  })));
  await page.goto('/panel/');
  await expect(page.locator('.w-media')).toBeVisible();
  await expect(page.locator('.w-media .volr')).toBeEnabled();
  await page.evaluate(() => { document.body.dataset.theme = 'macos'; document.body.classList.add('apple'); });
  // the demo replaces window.fetch, so page.route does not see the volume requests
  await page.evaluate(() => {
    const demo = window.fetch;
    window.__levels = [];
    window.fetch = (input, init) => {
      const url = new URL(typeof input === 'string' ? input : input.url, location.href);
      if (url.pathname.endsWith('/api/volume') && url.searchParams.has('level')) window.__levels.push(Number(url.searchParams.get('level')));
      return demo(input, init);
    };
  });
  const levels = () => page.evaluate(() => window.__levels);
  const side = page.locator('.w-media .vol'), box = await side.boundingBox();
  expect(box.height).toBeGreaterThan(box.width * 2);
  const before = Number(await page.locator('.w-media .volr').inputValue());
  const dir = before > 50 ? 1 : -1; // towards the middle
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.mouse.down();
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2 + dir * box.height * 0.2, { steps: 5 });
  await page.mouse.up();
  await expect.poll(async () => (await levels()).length).toBeGreaterThan(0);
  expect(Math.abs((await levels()).at(-1) - (before - dir * 20))).toBeLessThanOrEqual(1);
});

test('the icon size option scales the buttons', async ({ page }) => {
  await page.addInitScript(() => localStorage.setItem('pb-demo-config', JSON.stringify({
    night: { enabled: false }, rules: [], shortcuts: [], display: { language: 'en', theme: 'macos' },
    pages: [{ id: 'p', title: 'P', widgets: [
      { id: 'a', type: 'media', x: 0, y: 0, w: 6, h: 6, options: {} },
      { id: 'b', type: 'media', x: 6, y: 0, w: 6, h: 6, options: { iconSize: 150 } }] }],
  })));
  await page.goto('/panel/');
  const play = page.locator('.w-media .ic.play');
  await expect(play).toHaveCount(2);
  const width = async (i) => parseFloat(await play.nth(i).evaluate((e) => getComputedStyle(e).width));
  expect(await width(1) / await width(0)).toBeCloseTo(1.5, 1);
});
