// Death sequence probe: kills the golem and samples fade/respawn timing (dev server on :5173).
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const ctx = await b.newContext({ viewport: { width: 1024, height: 600 }, hasTouch: true, isMobile: true });
  await ctx.addInitScript(() => localStorage.setItem('golem.settings.v1', JSON.stringify({ quality: 'low', showStats: false })));
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', (e) => errs.push(String(e)));
  await p.goto('http://localhost:5173/'); await p.waitForTimeout(4000);
  await p.locator('[data-act="play"]').tap(); await p.waitForTimeout(3000);
  const shots = process.argv[2];
  await p.evaluate(() => {
    const g = window.golem.game, w = g.sim.world, pl = w.get(g.playerId);
    pl.pos.x = 30; pl.pos.z = 40; pl.hp = 1;
    for (let i = 0; i < 3; i++) { const e = w.spawnEnemy('warrior', 31 + i, 40); e.spawnTicks = 0; }
    window.__t0 = null; window.__log = [];
    const f = document.querySelector('#death-fade');
    setInterval(() => {
      if (g.deathTicks >= 0 && window.__t0 === null) window.__t0 = performance.now();
      if (window.__t0 !== null) window.__log.push([+((performance.now() - window.__t0) / 1000).toFixed(2), +getComputedStyle(f).opacity, +getComputedStyle(f.firstChild).opacity, g.deathTicks, +w.get(g.playerId).pos.x.toFixed(1), w.get(g.playerId).deadTicks]);
    }, 100);
  });
  const t0 = Date.now();
  let k = 0;
  while (Date.now() - t0 < 14000) {
    await p.waitForTimeout(500);
    const dt = await p.evaluate(() => window.__t0 === null ? -1 : (performance.now() - window.__t0) / 1000);
    if (shots && dt >= 0 && [0.8, 1.2, 2.2, 3.0, 4.4].some((s) => Math.abs(dt - s) < 0.3) && k < 8) { await p.screenshot({ path: `${shots}/death-${dt.toFixed(1)}.png` }); k++; }
  }
  const log = await p.evaluate(() => window.__log);
  console.log(log.filter((_, i) => i % 5 === 0).map((l) => l.join(' ')).join('\n'));
  console.log('errors:', errs);
  await b.close();
})();
