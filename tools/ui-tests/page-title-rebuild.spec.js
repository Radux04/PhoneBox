// The page's name shows when the page changes, not when a changed layout rebuilds the page on screen.
const { test, expect } = require('@playwright/test');

test('a rebuilt layout does not flash the page name', async ({ page }) => {
  await page.addInitScript(() => localStorage.setItem('pb-demo-config', JSON.stringify({
    night: { enabled: false }, rules: [], shortcuts: [],
    pages: ['a', 'b'].map((id) => ({ id, title: id, widgets: [{ id: 'w', type: 'label', x: 0, y: 0, w: 4, h: 2, options: { text: id } }] })),
  })));
  await page.goto('/panel/');
  await expect(page.locator('[data-id="a"] .w-label')).toBeVisible();
  const shown = await page.evaluate(async () => {
    const m = await import('/panel/main.js'), title = document.getElementById('ptitle');
    title.classList.remove('on');
    m.cfg.pages[0].widgets[0].options.text = 'changed';
    m.buildLayout();
    const rebuilt = title.classList.contains('on');
    m.goPage(1, true);
    return [document.querySelector('[data-id="a"]').textContent.includes('changed'), rebuilt, title.classList.contains('on')];
  });
  expect(shown).toEqual([true, false, true]);
});
