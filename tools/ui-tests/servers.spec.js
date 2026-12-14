// The Servers widget (Mac): a card per SSH host with CPU, memory, disks and processes, and the unreachable one in red.
const { test, expect } = require('@playwright/test');

test('the Servers widget shows each host and the one it cannot reach', async ({ page }) => {
  // the demo replaces window.fetch, so the widget's requests never reach page.route: answer them before the demo does
  await page.addInitScript(() => {
    const native = window.fetch;
    let demo = null;
    const json = (body) => new Response(JSON.stringify(body), { headers: { 'Content-Type': 'application/json' } });
    const servers = async (input, init) => {
      const url = new URL(typeof input === 'string' ? input : input.url, location.href);
      if (url.pathname.endsWith('/api/servers')) return json({ hosts: [
        { host: 'nas', ok: true, name: 'nas', cores: 4, cpu: 93, cpuHist: [10, 50, 93], mem: [6e9, 8e9], swap: [0, 1e9], load: [0.5, 0.4, 0.3],
          uptime: 90000, disks: [{ mount: '/', used: 4e11, total: 1e12 }], rx: 2048, tx: 1e6, procs: [{ name: 'java', cpu: 12.5, mem: 3 }] },
        { host: 'pi', ok: false, error: 'SSH non raggiungibile' },
      ] });
      return demo(input, init);
    };
    Object.defineProperty(window, 'fetch', { configurable: true, get: () => (demo ? servers : native), set: (f) => { demo = f; } });
  });
  await page.addInitScript(() => localStorage.setItem('pb-demo-config', JSON.stringify({
    night: { enabled: false }, rules: [], shortcuts: [],
    pages: [{ id: 'p', title: 'P', widgets: [{ id: 's', type: 'servers', x: 0, y: 0, w: 6, h: 8, options: {} }] }],
  })));
  await page.goto('/panel/');
  const hosts = page.locator('[data-id="p"] .sv-host');
  await expect(hosts).toHaveCount(2);
  await expect(hosts.nth(0)).toHaveClass(/\bok\b/);
  await expect(hosts.nth(0).locator('.sv-cpu')).toHaveClass(/\bbad\b/);
  await expect(hosts.nth(0).locator('.sv-bar')).toHaveCount(3); // RAM, swap, /
  await expect(hosts.nth(0).locator('.sv-proc')).toHaveText(/java/);
  await expect(hosts.nth(1)).toHaveClass(/\bdown\b/);
  await expect(hosts.nth(1)).toContainText('SSH non raggiungibile');
});
