// Measures the Web build in headless Chromium (Playwright): startup time until
// the engine has replaced its loading screen, frames per second, JS heap and
// console errors. Serves build/web itself. Usage:
//   tools/export_web.sh && node tools/measure_web.js [runs=3] [width=1600] [height=900]
// Note: without a GPU Chromium renders WebGL in software (SwiftShader), so the
// FPS value is a lower bound, not what players with a GPU will see.
const http = require('http');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const root = path.join(__dirname, '..', 'build', 'web');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
const [runs = 3, width = 1600, height = 900] = process.argv.slice(2).map(Number);

const server = http.createServer((req, res) => {
  const file = path.join(root, decodeURIComponent(req.url.split('?')[0]).replace(/^\/$/, '/index.html'));
  if (!file.startsWith(root) || !fs.existsSync(file)) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);
});

server.listen(0, '127.0.0.1', async () => {
  const url = `http://127.0.0.1:${server.address().port}/index.html`;
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const results = [];
  try {
    for (let r = 0; r < runs; r++) {
      const ctx = await browser.newContext({ viewport: { width, height } });
      const page = await ctx.newPage();
      const errors = [];
      page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
      page.on('pageerror', e => errors.push(e.message));
      const t0 = Date.now();
      await page.goto(url);
      await page.waitForFunction(() => !document.getElementById('status'), null, { timeout: 120000 });
      const startup = Date.now() - t0;
      await page.waitForTimeout(3000);
      const fps = await page.evaluate(() => new Promise(done => {
        let n = 0; const t = performance.now();
        const f = () => { n++; if (performance.now() - t < 5000) requestAnimationFrame(f); else done(n / ((performance.now() - t) / 1000)); };
        requestAnimationFrame(f);
      }));
      const heap = await page.evaluate(() => performance.memory ? performance.memory.usedJSHeapSize / 1048576 : -1);
      results.push({ startup_ms: startup, fps: +fps.toFixed(1), js_heap_mb: +heap.toFixed(1), errors });
      await ctx.close();
    }
  } finally {
    await browser.close();
    server.close();
  }
  console.log(JSON.stringify({ viewport: `${width}x${height}`, results }, null, 1));
  process.exit(results.every(r => r.errors.length === 0) ? 0 : 1);
});
