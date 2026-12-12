// 16 yön (22,5° adım) joystick hız testi: DÜNYA ve EKRAN hızı. Dev sunucu :5173 açıkken:
//   npx vite --port 5173 & node tests/joystick-16dir.cjs
// Ölçüt: tam itişte ekran hızı her yönde aynı (±%3), ekran yön hatası < 3°. Başarısızsa çıkış kodu 1.
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'] });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 800 }, hasTouch: true, isMobile: true });
  await ctx.addInitScript(() => localStorage.setItem('golem.settings.v1', JSON.stringify({ quality: 'low', showStats: false })));
  const p = await ctx.newPage();
  await p.goto('http://localhost:5173/'); await p.waitForTimeout(4000);
  await p.getByText('Oyna', { exact: true }).tap(); await p.waitForTimeout(2300);
  await p.evaluate(() => { const w = window.golem.sim.world; for (const e of [...w.entities.values()]) if (e.kind !== 'player') w.entities.delete(e.id); w.statics = null; /* hız ölçümü: çarpışma kapalı */ });
  const cdp = await ctx.newCDPSession(p);
  const t = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
  const state = () => p.evaluate(() => { const w = window.golem.sim.world; const pl = [...w.entities.values()].find(e => e.kind === 'player'); return { tick: w.tick, x: pl.pos.x, z: pl.pos.z }; });
  // Ekran uzayı: dünya birimi başına piksel = viewport yüksekliği / viewHeight (ortografik)
  const project = (x, z) => p.evaluate(([x, z]) => { const c = window.golem.game.renderer.iso.camera; const v = new c.position.constructor(x, 0, z); v.project(c); return [v.x * (c.right - c.left) / 2, v.y * (c.top - c.bottom) / 2]; }, [x, z]);
  const box = await p.evaluate(() => { const r = document.querySelector('.joy-base').getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2, r: r.width / 2 }; });
  const R = box.r, cx = box.x, cy = box.y;
  const rows = []; let fail = 0; const spd = [];
  for (let k = 0; k < 16; k++) {
    const deg = k * 22.5, rad = deg * Math.PI / 180;          // 0° = sağ, saat yönünün tersi (ekranda yukarı = 90°)
    const dx = Math.cos(rad), dy = -Math.sin(rad);
    await p.evaluate(() => { const w = window.golem.sim.world; const pl = [...w.entities.values()].find(e => e.kind === 'player'); pl.pos.x = 0; pl.pos.z = 0; });
    await t('touchStart', [{ x: cx, y: cy, id: 1 }]);
    for (let s = 1; s <= 6; s++) await t('touchMove', [{ x: cx + dx * R * 2 * s / 6, y: cy + dy * R * 2 * s / 6, id: 1 }]);
    await p.waitForFunction(async (t0) => window.golem.sim.world.tick > t0 + 6, (await state()).tick);
    const a = await state();
    await p.waitForFunction((t0) => window.golem.sim.world.tick > t0 + 30, a.tick);
    const c = await state();
    await t('touchEnd', []);
    const sec = (c.tick - a.tick) / 30;
    const world = Math.hypot(c.x - a.x, c.z - a.z) / sec;
    const [sx0, sy0] = await project(a.x, a.z), [sx1, sy1] = await project(c.x, c.z);
    const screen = Math.hypot(sx1 - sx0, sy1 - sy0) / sec;
    const ang = Math.atan2(sy1 - sy0, sx1 - sx0) * 180 / Math.PI;
    const err = Math.abs(((ang - deg + 540) % 360) - 180);
    spd.push(screen);
    if (err > 3) fail++;
    rows.push(`${String(deg).padStart(5)}°\tdünya ${world.toFixed(2)} b/s\tekran ${screen.toFixed(2)} b/s\työn hatası ${err.toFixed(1)}°`);
    await p.waitForTimeout(150);
  }
  const mn = Math.min(...spd), mx = Math.max(...spd);
  if ((mx - mn) / mx > 0.03) fail++;
  console.log(rows.join('\n'));
  console.log(`ekran hızı min ${mn.toFixed(2)} / maks ${mx.toFixed(2)} (fark %${((mx - mn) / mx * 100).toFixed(1)})  ->  ${fail ? 'KALDI' : 'GEÇTİ'}`);
  await b.close();
  process.exit(fail ? 1 : 0);
})();
