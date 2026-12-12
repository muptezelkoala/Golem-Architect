// First-combat hitch probe (item 3): drives the golem into the west camp in a fresh page and reports the
// longest CPU-side frame (tick + scene prep + HUD, draw submission excluded) and the longest draw submission,
// for the first seconds of combat. Software GL: only compare runs with each other, not with devices.
//   npx vite --port 5173 & node tests/firstcombat.cjs [runs]
const { chromium } = require('playwright');
(async () => {
  const runs = Number(process.argv[2]) || 3;
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const res = [];
  for (let r = 0; r < runs; r++) {
    const ctx = await b.newContext({ viewport: { width: 1024, height: 600 }, hasTouch: true, isMobile: true });
    await ctx.addInitScript(() => localStorage.setItem('golem.settings.v1', JSON.stringify({ quality: 'low', showStats: false, fps30: false, dynRes: false })));
    const p = await ctx.newPage();
    await p.goto('http://localhost:5173/');
    await p.waitForTimeout(4000);
    await p.locator('[data-act="play"]').tap();
    await p.waitForTimeout(3000);
    const out = await p.evaluate(async () => {
      const g = window.golem.game;
      const w = g.sim.world, pid = g.playerId, pl = w.get(pid);
      const rec = { cpu: [], submit: [], tick: 0 };
      const ot = g.tick.bind(g);
      g.tick = () => { const t = performance.now(); ot(); rec.tick += performance.now() - t; };
      const of = g.frame.bind(g);
      g.frame = (a, dt) => { const t = performance.now(); const tk = rec.tick; rec.tick = 0; of(a, dt); const el = performance.now() - t; const sub = g.renderer.submitMs; rec.cpu.push({ ms: tk + el - sub, sub, t: performance.now(), ev: w.events.map((e) => e.type).join(',') }); };
      // teleport next to the west camp (-21, 16) and walk in, attacking
      pl.pos.x = -9; pl.pos.z = 16; pl.hp = pl.maxHp = 1e9;
      const t0 = performance.now();
      while (performance.now() - t0 < 9000) {
        g.dispatch({ type: 'MoveDir', entityId: pid, x: -1, z: 0 });
        g.dispatch({ type: 'Attack', entityId: pid, targetId: 0 });
        await new Promise((r) => setTimeout(r, 50));
      }
      return rec;
    });
    // frames until 3 s after the first frame where enemies noticed (cpu list is for the whole 9 s; report overall and first 40 frames after first damage)
    const top = out.cpu.map((c, i) => ({ i, ...c })).sort((a, b) => b.ms - a.ms).slice(0, 4).map((c) => `#${c.i} ${c.ms.toFixed(1)}ms [${c.ev}]`);
    console.log(`  koşu ${r + 1}: hasar olayı ${out.cpu.filter((c) => c.ev.includes('damage')).length} kare · en uzun 4: ${top.join(' | ')}`);
    const cpu = out.cpu.map((c) => c.ms), sub = out.submit = out.cpu.map((c) => c.sub);
    const max = (a) => a.reduce((m, v) => Math.max(m, v), 0);
    const first = out.cpu.slice(0, 60);
    const fd = out.cpu.find((c) => c.ev.includes('damage')), fw = out.cpu.find((c) => c.ev.includes('windup'));
    res.push({ firstDamage: fd ? fd.ms : 0, firstWindup: fw ? fw.ms : 0, frames: cpu.length, cpuMax: max(cpu), cpuMaxFirst60: max(first.map((c) => c.ms)), subMax: max(sub), cpuMed: cpu.slice().sort((a, b) => a - b)[Math.floor(cpu.length / 2)] });
    await ctx.close();
  }
  console.log(JSON.stringify(res.map((r) => Object.fromEntries(Object.entries(r).map(([k, v]) => [k, Math.round(v * 10) / 10])))));
  const avg = (k) => (res.reduce((s, r) => s + r[k], 0) / res.length).toFixed(1);
  console.log(`ort: ilk hasar karesi ${avg('firstDamage')} ms · ilk saldırı hazırlığı karesi ${avg('firstWindup')} ms · en uzun CPU kare ${avg('cpuMax')} ms · ilk 60 karede ${avg('cpuMaxFirst60')} ms · en uzun çizim gönderimi ${avg('subMax')} ms · medyan CPU ${avg('cpuMed')} ms`);
  await b.close();
})();
