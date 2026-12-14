// The Servers widget (Mac): btop-like boxes per SSH host (cpu with cores, mem, net, proc), and the unreachable one in red.
const { test, expect } = require('@playwright/test');

const hist = (n, f) => Array.from({ length: n }, (_, i) => f(i));
const OMV = {
  host: 'phonebox@omv', ok: true, name: 'OMV', ncpu: 24, model: 'Intel(R) Xeon(R) CPU E5-2620 v2 @ 2.10GHz', kernel: '6.12.95+deb12-amd64', temp: 29,
  cpu: 93, cores: [12, 40, 93, 5, ...Array.from({ length: 20 }, (_, i) => (i * 17) % 100)], load: [1.02, 1.27, 1.57], uptime: 190000,
  mem: { total: 135e9, used: 7.6e9, avail: 127.5e9, cached: 21e9, free: 109e9 }, swap: [0, 9e9],
  disks: [{ mount: '/', used: 34e9, total: 124e9 }, { mount: 'md0', used: 4.8e12, total: 19.9e12 }],
  rx: 2048, tx: 1.2e6, hist: { cpu: hist(90, (i) => 20 + 30 * Math.sin(i / 6) + (i % 7) * 3), rx: hist(90, (i) => 5e5 + 4e5 * Math.sin(i / 4)), tx: hist(90, (i) => 2e5 + 1e5 * Math.cos(i / 5)), mem: [] },
  procs: [{ pid: 1164, user: 'root', cpu: 12.4, mem: 0.1, rss: 127e6, name: 'tailscaled' }, { pid: 24796, user: 'TimeMachine', cpu: 4.2, mem: 0, rss: 24e6, name: 'smbd' }],
};

async function show(page, hosts, options = {}) {
  // the demo replaces window.fetch, so the widget's requests never reach page.route: answer them before the demo does
  await page.addInitScript((hosts) => {
    const native = window.fetch;
    let demo = null;
    const servers = async (input, init) => {
      const url = new URL(typeof input === 'string' ? input : input.url, location.href);
      if (url.pathname.endsWith('/api/servers')) return new Response(JSON.stringify({ hosts }), { headers: { 'Content-Type': 'application/json' } });
      return demo(input, init);
    };
    Object.defineProperty(window, 'fetch', { configurable: true, get: () => (demo ? servers : native), set: (f) => { demo = f; } });
  }, hosts);
  await page.addInitScript((options) => localStorage.setItem('pb-demo-config', JSON.stringify({
    night: { enabled: false }, rules: [], shortcuts: [],
    pages: [{ id: 'p', title: 'P', widgets: [{ id: 's', type: 'servers', x: 0, y: 0, w: 12, h: 12, options }] }],
  })), options);
  await page.goto('/panel/');
}

test('the Servers widget draws a host like btop', async ({ page }) => {
  await show(page, [OMV]);
  const host = page.locator('[data-id="p"] .zt-host');
  await expect(host).toHaveCount(1);
  await expect(host.locator('.zt-cpu .zt-r')).toContainText('OMV');
  await expect(host.locator('.zt-cores .zt-core')).toHaveCount(24);
  await expect(host.locator('.zt-model')).toContainText('29°C');
  await expect(host.locator('.zt-mem .zt-mrow')).toHaveCount(6); // used, available, cached, swap, two disks
  await expect(host.locator('.zt-pr')).toHaveCount(2);
  await expect(host.locator('.zt-pr').first()).toContainText('tailscaled');
  await page.locator('[data-id="p"] .w-servers').screenshot({ path: test.info().outputPath('servers.png') });
});

test('the Servers widget shows the host it cannot reach, and only the chosen one', async ({ page }) => {
  await show(page, [OMV, { host: 'pi', ok: false, error: 'SSH non raggiungibile' }], { host: 'pi' });
  const host = page.locator('[data-id="p"] .zt-host');
  await expect(host).toHaveCount(1);
  await expect(host).toHaveClass(/\bdown\b/);
  await expect(host).toContainText('SSH non raggiungibile');
});
