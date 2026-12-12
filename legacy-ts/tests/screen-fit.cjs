// Ekran sığdırma testi: farklı çözünürlüklerde ana menü, oyun görünümü ve kontroller ekrana tam sığıyor mu?
// Dev sunucu :5173 açıkken:  npx vite --port 5173 & node tests/screen-fit.cjs [ekran-goruntusu-klasoru]
// Her çözünürlükte: ana menü kaydırmasız sığar, canvas = görünür alan, golem ekran merkezinde ve tam görünür,
// 7 kontrol (joystick + 6 buton) + HP + duraklat ekran içinde, kamera görünür alanı sınırlar içinde. Başarısızsa çıkış 1.
const { chromium } = require('playwright');
const SIZES = [[800, 360], [915, 412], [1152, 720], [2304, 1440], [1024, 768]];
const out = process.argv[2];
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  let fail = 0;
  const ok = (c, m) => { console.log(`${c ? 'ok  ' : 'FAIL'} ${m}`); if (!c) fail++; };
  for (const [W, H] of SIZES) {
    const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
    await ctx.addInitScript(() => localStorage.setItem('golem.settings.v1', JSON.stringify({ quality: 'low', showStats: true })));
    const p = await ctx.newPage();
    await p.goto('http://localhost:5173/'); await p.waitForTimeout(4500);
    const tag = `${W}×${H}`;
    // --- ana menü
    const m = await p.evaluate(() => {
      const sp = document.querySelector('[data-screen="main"] .side-panel'), logo = document.querySelector('[data-screen="main"] .logo');
      const last = [...document.querySelectorAll('[data-screen="main"] .side-panel > *')].pop();
      return { sh: sp.scrollHeight, ch: sp.clientHeight, logoTop: logo.getBoundingClientRect().top, lastBottom: last.getBoundingClientRect().bottom };
    });
    ok(m.sh <= m.ch + 1 && m.logoTop >= 0 && m.lastBottom <= H, `${tag} ana menü sığar (içerik ${m.sh}/${m.ch}, logo üstü ${m.logoTop.toFixed(0)}, son öğe alt ${m.lastBottom.toFixed(0)})`);
    if (out) await p.screenshot({ path: `${out}/menu-${W}x${H}.png` });
    // --- oyun
    await p.getByText('Oyna', { exact: true }).tap(); await p.waitForTimeout(3000);
    await p.evaluate(() => { const w = window.golem.sim.world; for (const e of [...w.entities.values()]) if (e.kind !== 'player') w.entities.delete(e.id); });
    await p.waitForTimeout(500);
    const g = await p.evaluate(() => {
      const gm = window.golem.game, r = gm.renderer, c = r.renderer.domElement, iso = r.iso;
      const pl = [...window.golem.sim.world.entities.values()].find((e) => e.kind === 'player');
      const cam = iso.camera, v = new cam.position.constructor(pl.pos.x, pl.y, pl.pos.z).project(cam);
      const box = (s) => { const e = document.querySelector(s); if (!e) return null; const q = e.getBoundingClientRect(); return { l: q.left, t: q.top, r: q.right, b: q.bottom }; };
      const ids = ['.joy-base', '.act-attack', '.act-skill1', '.act-skill2', '.act-skill3', '.act-skill4', '.act-dodge', '#hp', '#btn-pause'];
      return { cw: c.clientWidth, ch: c.clientHeight, vw: iso.viewWidth, vh: iso.viewHeight, sx: (v.x + 1) / 2 * c.clientWidth, sy: (1 - v.y) / 2 * c.clientHeight, boxes: ids.map((s) => [s, box(s)]) };
    });
    ok(g.cw === W && g.ch === H, `${tag} canvas görünür alanı doldurur (${g.cw}×${g.ch})`);
    ok(Math.abs(g.sx - W / 2) < 2 && Math.abs(g.sy - H / 2) < 2, `${tag} golem ekran merkezinde (${g.sx.toFixed(0)}, ${g.sy.toFixed(0)}) · kamera ${g.vw.toFixed(1)}×${g.vh.toFixed(1)} birim`);
    const asp = W / H, wantW = Math.min(25, Math.max(21, 13 * asp));
    ok(Math.abs(g.vw - wantW) < 0.01 && g.vw / g.vh > asp - 0.01 && g.vw / g.vh < asp + 0.01, `${tag} kamera oranı ekrana uyar, genişlik ${g.vw.toFixed(1)} ∈ [21, 25]`);
    // golem gövdesi (yaklaşık 2 birim yüksek) görünür
    const ppu = g.ch / g.vh;
    ok(g.sy - 2.2 * ppu > 0 && g.sy + 0.6 * ppu < H, `${tag} golem tam görünür (yüksekliği ~${(2.2 * ppu).toFixed(0)} px)`);
    let inside = true, bad = [];
    for (const [s, q] of g.boxes) { if (!q) { if (!s.includes('pause')) { inside = false; bad.push(s + ':yok'); } continue; } if (q.l < 0 || q.t < 0 || q.r > W || q.b > H) { inside = false; bad.push(s); } }
    ok(inside, `${tag} tüm kontroller ekran içinde${bad.length ? ' — taşan: ' + bad.join(', ') : ''}`);
    if (out) await p.screenshot({ path: `${out}/game-${W}x${H}.png` });
    // --- Ekran bilgisi
    if (W === 800) {
      await p.locator('#btn-pause').first().tap().catch(() => {});
      await p.waitForTimeout(400);
      await p.locator('.screen.active [data-act="settings"]').first().tap().catch(() => {});
      await p.waitForTimeout(300);
      await p.locator('[data-act="screen-info"]').tap(); await p.waitForTimeout(300);
      const txt = await p.locator('.info-text').inputValue();
      ok(/EKRAN BİLGİSİ/.test(txt) && /Güvenli alan/.test(txt) && /Canvas/.test(txt) && /Kamera/.test(txt), 'Ekran bilgisi metni dolu ve kopyalanabilir alanda');
      if (out) { await p.screenshot({ path: `${out}/info-${W}x${H}.png` }); require('fs').writeFileSync(`${out}/info.txt`, txt); }
    }
    await ctx.close();
  }
  await b.close();
  process.exit(fail ? 1 : 0);
})();
