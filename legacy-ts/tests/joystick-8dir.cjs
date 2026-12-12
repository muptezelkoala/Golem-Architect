// 8-direction joystick speed/direction check. Run with the dev server on :5173:
//   npx vite --port 5173 & node tests/joystick-8dir.cjs
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'] });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 800 }, hasTouch: true, isMobile: true });
  await ctx.addInitScript(() => localStorage.setItem('golem.settings.v1', JSON.stringify({ quality: 'low', showStats: false })));
  const p = await ctx.newPage();
  await p.goto('http://localhost:5173/'); await p.waitForTimeout(4000);
  await p.getByText('Oyna', { exact: true }).tap(); await p.waitForTimeout(800);
  await p.waitForTimeout(1500);
  await p.evaluate(() => { const w = window.golem.sim.world; for (const e of [...w.entities.values()]) if (e.kind !== 'player') w.entities.delete(e.id); w.statics = null; /* hız ölçümü: çarpışma kapalı */ });
  const cdp = await ctx.newCDPSession(p);
  const t = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
  const state = () => p.evaluate(() => { const w = window.golem.sim.world; const pl = [...w.entities.values()].find(e => e.kind === 'player'); return { tick: w.tick, x: pl.pos.x, z: pl.pos.z, max: pl.moveSpeed }; });
  const project = (x, z) => p.evaluate(([x, z]) => { const v = new (window.golem.game.renderer.iso.camera.position.constructor)(x, 0, z); v.project(window.golem.game.renderer.iso.camera); return [v.x * 640, -v.y * 400]; }, [x, z]);
  const dirs = [['Yukarı',0,-1],['Aşağı',0,1],['Sağ',1,0],['Sol',-1,0],['Sağ-üst',1,-1],['Sol-üst',-1,-1],['Sağ-alt',1,1],['Sol-alt',-1,1]];
  const box = await p.evaluate(() => { const r = document.querySelector('.joy-base').getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2, r: r.width / 2, short: Math.min(innerWidth, innerHeight), left: r.left, bottom: innerHeight - r.bottom }; });
  const R = box.r; const cx = box.x, cy = box.y;
  console.log(`taban çap ${(box.r * 2).toFixed(0)}px = kısa kenarın %${(box.r * 200 / box.short).toFixed(0)}, sol boşluk ${box.left.toFixed(0)}px, alt boşluk ${box.bottom.toFixed(0)}px`);
  // Ring dışına dokunuş: joystick etkilenmemeli
  await t('touchStart', [{ x: cx + R * 2.5, y: cy, id: 9 }]); await p.waitForTimeout(300);
  const outside = await p.evaluate(() => document.querySelector('.joy-base').classList.contains('active'));
  await t('touchEnd', []);
  console.log(`Halka dışı dokunuş joystick'i ${outside ? 'AKTİF ETTİ (HATA)' : 'etkilemedi (ok)'}`);
  const rows = [];
  for (const push of [2.0, 0.5]) for (const [name, dx, dy] of dirs) {
    await p.evaluate(() => { const w = window.golem.sim.world; const pl = [...w.entities.values()].find(e => e.kind === 'player'); pl.pos.x = 0; pl.pos.z = 0; });
    const len = Math.hypot(dx, dy); const tx = cx + dx / len * R * push, ty = cy + dy / len * R * push;
    await t('touchStart', [{ x: cx, y: cy, id: 1 }]);
    for (let k = 1; k <= 6; k++) await t('touchMove', [{ x: cx + (tx - cx) * k / 6, y: cy + (ty - cy) * k / 6, id: 1 }]);
    await p.waitForFunction(async (t0) => window.golem.sim.world.tick > t0 + 6, (await state()).tick);
    const a = await state();
    await p.waitForFunction((t0) => window.golem.sim.world.tick > t0 + 30, a.tick);
    const c = await state();
    await t('touchEnd', []);
    const dist = Math.hypot(c.x - a.x, c.z - a.z); const sec = (c.tick - a.tick) / 30;
    const [sx0, sy0] = await project(a.x, a.z); const [sx1, sy1] = await project(c.x, c.z);
    const screenAng = Math.atan2(sy1 - sy0, sx1 - sx0) * 180 / Math.PI; const wantAng = Math.atan2(dy, dx) * 180 / Math.PI;
    let err = Math.abs(((screenAng - wantAng + 540) % 360) - 180);
    rows.push(`${push === 2 ? 'Tam (2×R)' : 'Yarım (0.5R)'}\t${name.padEnd(8)}\t${(dist / sec).toFixed(2)} b/s\t(${(dist / sec / c.max * 100).toFixed(0)}%)\tekran yön hatası ${err.toFixed(1)}°`);
    await p.waitForTimeout(200);
  }
  // Taban sabit mi + parmak dışarı çıkınca topuz kenarda mı
  await t('touchStart', [{ x: cx, y: cy, id: 1 }]); await t('touchMove', [{ x: cx + R * 3, y: cy, id: 1 }]); await p.waitForTimeout(200);
  const kb = await p.evaluate(() => { const r = document.querySelector('.joy-base').getBoundingClientRect(), k = document.querySelector('.joy-knob').getBoundingClientRect(); return { baseX: r.left + r.width / 2, kx: k.left + k.width / 2 }; });
  await t('touchEnd', []); await p.waitForTimeout(100);
  const after = await p.evaluate(() => { const k = document.querySelector('.joy-knob').getBoundingClientRect(), r = document.querySelector('.joy-base').getBoundingClientRect(); return k.left + k.width / 2 - (r.left + r.width / 2); });
  console.log(`Taban kaydı ${(kb.baseX - cx).toFixed(1)}px, topuz kenarda ${((kb.kx - kb.baseX) / R).toFixed(2)}R, bırakınca merkez sapması ${after.toFixed(1)}px`);
  console.log(rows.join('\n'));
  await b.close();
})();
