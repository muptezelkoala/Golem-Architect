// Real-browser UI check (Aşama 19): headless Chromium (playwright-core) against the dev server. Numbers only, no screenshots.
//   npm run test:ui        Needs playwright-core + a chromium (npx playwright-core install chromium-headless-shell) and,
//   on bare systems, the browser's shared libraries on LD_LIBRARY_PATH. Without a browser it prints "atlandı" and exits 0.
// Checks per viewport (16:10, 20:9, 16:9): every window is opaque (alpha 1, no gradient), covers the viewport, nothing of the
// world / HUD is hit inside it, the HUD is hidden, the tab strip is on its own row, fonts / contrast within limits, the inventory
// grid order and preview canvas, the main menu touch drag turns the golem, save cost.
import { spawn } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';

let chromium;
try {
  ({ chromium } = await import('playwright-core'));
} catch {
  console.log('ui: playwright-core yok, atlandı (npm i -D playwright-core)');
  process.exit(0);
}
const PORT = Number(process.env.UITEST_PORT ?? 5198);
const BASE = process.env.UITEST_URL ?? `http://127.0.0.1:${PORT}/`;
let server = null;
const up = async () => { try { return (await fetch(BASE)).ok; } catch { return false; } };
if (!(await up())) {
  server = spawn('npx', ['vite', '--port', String(PORT), '--host', '127.0.0.1', '--strictPort'], { stdio: 'ignore' });
  for (let i = 0; i < 60 && !(await up()); i++) await new Promise((r) => setTimeout(r, 1000));
}
const launch = () => chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'] });
let browser;
try {
  browser = await launch();
  await browser.close(); // availability check; each viewport gets a fresh browser (SwiftShader runs out of contexts otherwise)
} catch (e) {
  console.log('ui: tarayıcı başlamadı, atlandı —', String(e.message).split('\n')[0]);
  server?.kill();
  process.exit(0);
}

let bad = 0, n = 0;
const out = { views: {} };
const ok = (c, m) => { n++; if (!c) bad++; console.log(`${c ? 'ok  ' : 'FAIL'} ui: ${m}`); };

const VIEWS = { '16:10': [1280, 800], '20:9': [1280, 576], '16:9': [1280, 720] };
const WINDOWS = ['inventory', 'map', 'quests', 'codex', 'skills'];

for (const [name, [w, h]] of Object.entries(VIEWS)) {
  browser = await launch();
  // The software GL (SwiftShader) sometimes fails to give the game a context: retry the page a few times.
  let ctx, p;
  for (let attempt = 1; attempt <= 4; attempt++) {
    ctx = await browser.newContext({ viewport: { width: w, height: h }, hasTouch: true, deviceScaleFactor: 1 });
    p = await ctx.newPage();
    p.on('pageerror', (e) => ok(false, `${name}: sayfa hatası ${e.message}`));
    await p.goto(`${BASE}?q=low&debug=1`, { waitUntil: 'load' });
    try {
      await p.waitForSelector('.screen.active[data-screen="main"]', { state: 'attached', timeout: 45000 });
      break;
    } catch {
      console.log(`ui: ${name}: ana menü gelmedi (deneme ${attempt}), yeniden`);
      await ctx.close();
      if (attempt === 4) throw new Error('ana menü açılmadı');
    }
  }
  const L = (m) => `${name}: ${m}`;
  const R = (out.views[name] = {});

  // --- main menu
  const labels = await p.evaluate(() => [...document.querySelectorAll('[data-screen="main"] button')].filter((b) => !b.hidden).map((b) => b.textContent.trim()));
  ok(['Yeni Oyun', 'Yükle', 'Ayarlar'].every((t) => labels.includes(t)) && !labels.includes('Golem') && !labels.includes('Görevler') && !labels.includes('Oyna') && labels.some((t) => t.startsWith('Stres')), L(`ana menü düğmeleri: ${labels.join(' / ')}`));
  ok(!labels.includes('Devam Et'), L('kayıt yokken "Devam Et" gizli'));
  const cdp = await ctx.newCDPSession(p);
  const touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
  const turn = () => p.evaluate(() => window.golem.game.renderer.showroom.turn);
  const t0 = await turn();
  await touch('touchStart', w * 0.7, h / 2);
  for (let i = 1; i <= 10; i++) await touch('touchMove', w * 0.7 + i * 20, h / 2);
  await touch('touchEnd');
  const dTurn = (await turn()) - t0;
  R.dragTurn = dTurn;
  ok(dTurn > 1.2, L(`ana menüde dokunmatik sürükleme golemi döndürdü (+${dTurn.toFixed(2)} rad, otomatik dönüş ~0.1)`));

  // --- run
  await p.evaluate(() => window.golem.game.startWorld());
  await p.waitForFunction(() => window.golem.game.mode === 'playing', null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(() => { const g = window.golem.game; if (g.mode === 'dialog' || g.dialog) g.closeDialog(); });
  await p.waitForFunction(() => window.golem.game.mode === 'playing', null, { timeout: 20000 });
  const hud = await p.evaluate(() => {
    const r = (s) => { const e = document.querySelector(s); if (!e) return null; const b = e.getBoundingClientRect(); return { x: b.x, y: b.y, w: b.width, h: b.height }; };
    const rects = [...document.querySelectorAll('#hud .act, #hud .joy-base')].filter((e) => e.getClientRects().length).map((e) => { const b = e.getBoundingClientRect(); return { x: b.x, y: b.y, w: b.width, h: b.height }; });
    const tabs = [...document.querySelectorAll('#tabbar button')].map((e) => { const b = e.getBoundingClientRect(); return { x: b.x, y: b.y, w: b.width, h: b.height, label: e.querySelector('span')?.textContent, svg: !!e.querySelector('svg') }; });
    const quest = document.querySelector('#quest');
    return { tabbar: r('#tabbar'), rects, tabs, questLines: quest && !quest.hidden ? quest.children.length : 0 };
  });
  const ov = (a, b) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
  ok(hud.tabs.length === 5 && hud.tabs.every((t) => t.w >= 47.5 && t.h >= 47.5 && t.svg && t.label), L(`sekme düğmeleri: 5, ≥48 css px, ikon + etiket (${hud.tabs.map((t) => t.label).join(',')})`));
  ok(!hud.rects.some((r) => ov(r, hud.tabbar)), L('sekme çubuğu joystick / skill düğmelerine binmiyor'));
  ok(hud.questLines <= 2, L(`görev izleyici ≤ 2 satır (${hud.questLines})`));

  // --- windows
  const probe = (kind) => {
    const sc = document.querySelector('#menus .screen.active');
    const cs = getComputedStyle(sc);
    const rgba = cs.backgroundColor.match(/[\d.]+/g).map(Number);
    const b = sc.getBoundingClientRect();
    const W = innerWidth, H = innerHeight;
    let leaks = 0, samples = 0;
    for (let i = 1; i < 12; i++) for (let j = 1; j < 8; j++) {
      const e = document.elementFromPoint((W * i) / 12, (H * j) / 8);
      samples++;
      if (!e || !(e.closest('.screen') === sc || e.closest('#win-tabs') || e.closest('#confirm'))) leaks++;
    }
    const hudEl = document.getElementById('hud');
    const hudHidden = getComputedStyle(hudEl).display === 'none' || [...hudEl.querySelectorAll('.act, .joy-base, #tabbar, #btn-pause')].every((e) => e.getClientRects().length === 0);
    const strip = document.getElementById('win-tabs');
    const sb = strip.getBoundingClientRect();
    const stripShown = getComputedStyle(strip).display !== 'none';
    // content below the strip: every visible descendant box starts at/after the strip's bottom
    let minTop = 1e9;
    if (stripShown) sc.querySelectorAll('*').forEach((e) => { const r = e.getBoundingClientRect(); if (r.height > 0 && r.width > 0 && getComputedStyle(e).position !== 'absolute') minTop = Math.min(minTop, r.top); });
    // fonts + contrast
    const lum = (c) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2]); };
    const parse = (s) => (s.match(/[\d.]+/g) ?? [0, 0, 0, 0]).map(Number);
    const bgOf = (el) => { let c = [18, 17, 24]; const chain = []; for (let e = el; e; e = e.parentElement) chain.push(e); for (const e of chain.reverse()) { const v = parse(getComputedStyle(e).backgroundColor); const a = v.length > 3 ? v[3] : 1; if (a > 0) c = [0, 1, 2].map((k) => v[k] * a + c[k] * (1 - a)); } return c; };
    let minFont = 99, maxFont = 0, worst = 99, worstEl = '';
    sc.querySelectorAll('*').forEach((e) => {
      if (!e.getClientRects().length || ![...e.childNodes].some((x) => x.nodeType === 3 && x.textContent.trim())) return;
      if (e.closest('canvas, .map-host, .logo, :disabled, .none, .empty, .locked, .unknown')) return;
      const st = getComputedStyle(e), fs = parseFloat(st.fontSize);
      minFont = Math.min(minFont, fs); maxFont = Math.max(maxFont, fs);
      const fg = parse(st.color), bg = bgOf(e);
      const l1 = lum(fg), l2 = lum(bg), cr = (Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05);
      if (cr < worst) { worst = cr; worstEl = (e.className || e.tagName) + ':' + e.textContent.trim().slice(0, 18); }
    });
    return { kind, alpha: rgba.length > 3 ? rgba[3] : 1, bgImage: cs.backgroundImage, rect: [b.x, b.y, b.width, b.height], W, H, leaks, samples, hudHidden, stripShown, stripBottom: sb.bottom, stripTop: sb.top, minTop, minFont, maxFont, worst, worstEl };
  };
  for (const tab of WINDOWS) {
    await p.evaluate((t) => { const g = window.golem.game; g.materials.wood = 7; g.materials.stone = 3; if (!g.inventory.length) g.inventory.push('chest_rare', 'chest_rare'); g.openTab(t); }, tab);
    await p.waitForTimeout(tab === 'map' ? 600 : 350);
    const r = await p.evaluate(probe, tab);
    R[tab] = r;
    ok(r.alpha === 1 && r.bgImage === 'none', L(`${tab}: arka plan alfa=${r.alpha}, gradyan ${r.bgImage === 'none' ? 'yok' : 'VAR'}`));
    ok(r.rect[0] === 0 && r.rect[1] === 0 && Math.round(r.rect[2]) === r.W && Math.round(r.rect[3]) === r.H, L(`${tab}: ekranı tam kaplıyor (${r.rect.map(Math.round).join('x')} / ${r.W}x${r.H})`));
    ok(r.leaks === 0, L(`${tab}: ${r.samples} noktada dünya/HUD sızıntısı ${r.leaks}`));
    ok(r.hudHidden, L(`${tab}: HUD (skill, joystick, çubuk) gizli`));
    ok(r.stripShown && r.minTop >= r.stripBottom - 0.5, L(`${tab}: sekme şeridi kendi satırında (şerit alt ${r.stripBottom.toFixed(0)}, içerik üst ${r.minTop.toFixed(0)})`));
    ok(r.minFont >= 10.5 && r.maxFont <= 28, L(`${tab}: yazı boyutları ${r.minFont.toFixed(1)}–${r.maxFont.toFixed(1)} px`));
    ok(r.worst >= 4.5, L(`${tab}: en düşük kontrast ${r.worst.toFixed(2)} (${r.worstEl})`));
    if (tab === 'inventory') {
      const inv = await p.evaluate(() => {
        const cells = [...document.querySelectorAll('.inv-grid .inv-cell')].map((c) => ({ kind: c.dataset.kind, name: c.querySelector('.nm')?.textContent ?? '', rarity: [...c.classList].find((k) => k.startsWith('rarity-')) }));
        const pv = window.golem.game.menus.preview;
        return { cells, cats: document.querySelectorAll('.inv-cats').length, size: pv.size, open: pv.isOpen, openMs: window.golem.game.menus.lastOpenMs, slots: document.querySelectorAll('.inv-slots .inv-cell').length };
      });
      const firstMat = inv.cells.findIndex((c) => c.kind === 'material');
      ok(inv.cats === 0 && inv.slots === 6, L('envanter: kategori sekmesi yok, 6 slot'));
      ok(inv.cells.length > 0 && (firstMat < 0 || inv.cells.slice(firstMat).every((c) => c.kind === 'material')) && inv.cells.every((c) => c.name.length > 0), L(`envanter: tek ızgara ${inv.cells.length} hücre, uzuvlar sonra malzemeler, adlar dolu`));
      ok(inv.open && inv.size.w > 20 && inv.size.h > 20, L(`önizleme canvas ${inv.size.w}x${inv.size.h} > 0`));
      const a0 = await p.evaluate(() => window.golem.game.menus.preview.angle);
      const box = await p.evaluate(() => { const b = document.querySelector('.inv-preview-canvas').getBoundingClientRect(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 }; });
      await touch('touchStart', box.x, box.y);
      for (let i = 1; i <= 8; i++) await touch('touchMove', box.x + i * 15, box.y);
      await touch('touchEnd');
      const a1 = await p.evaluate(() => window.golem.game.menus.preview.angle);
      ok(a1 - a0 > 0.8, L(`önizleme sürükleyince döndü (+${(a1 - a0).toFixed(2)} rad)`));
      R.inventoryOpenMs = inv.openMs;
      // detail strip must not cover the grid
      await p.evaluate(() => document.querySelector('.inv-grid .inv-cell')?.click());
      const gap = await p.evaluate(() => { const g = document.querySelector('.inv-grid').getBoundingClientRect(), d = document.querySelector('.inv-detail'); const dr = d.getBoundingClientRect(); return { hidden: d.hidden, gridBottom: g.bottom, detailTop: dr.top }; });
      ok(!gap.hidden && gap.detailTop >= gap.gridBottom - 0.5, L('detay şeridi ızgaranın altında (üstünü kapatmıyor)'));
    }
    await p.evaluate(() => window.golem.game.menus.show('none'));
    await p.evaluate(() => { window.golem.game.resume?.(); });
  }
  // other windows
  for (const sc of ['settings', 'slots', 'station', 'trade', 'master']) {
    await p.evaluate((s) => { const g = window.golem.game; g.pause(); g.menus.show(s); }, sc);
    await p.waitForTimeout(200);
    const r = await p.evaluate(probe, sc);
    R[sc] = r;
    ok(r.alpha === 1 && r.bgImage === 'none' && r.leaks === 0 && r.hudHidden && r.rect[0] === 0 && Math.round(r.rect[2]) === r.W && Math.round(r.rect[3]) === r.H, L(`${sc}: opak, tam ekran, sızıntı yok, HUD gizli`));
    ok(r.minFont >= 10.5 && r.worst >= 4.5, L(`${sc}: yazı ≥ 10.5 px, kontrast ${r.worst.toFixed(2)} (${r.worstEl})`));
  }
  // save cost (auto slot) and slot round trip in the real storage
  const sv = await p.evaluate(() => {
    const g = window.golem.game; g.resume?.();
    const ms = []; for (let i = 0; i < 20; i++) { g.saveNow(); ms.push(g.lastSaveMs); }
    return { ms, kb: JSON.stringify(g.save).length / 1024 };
  });
  R.saveMs = { max: Math.max(...sv.ms), mean: sv.ms.reduce((a, b) => a + b, 0) / sv.ms.length, kb: sv.kb };
  ok(R.saveMs.max < 8, L(`kayıt süresi ort ${R.saveMs.mean.toFixed(2)} ms, en çok ${R.saveMs.max.toFixed(2)} ms (${sv.kb.toFixed(1)} KB)`));
  await ctx.close();
  await browser.close();
}
server?.kill();
mkdirSync(new URL('../../logs/', import.meta.url), { recursive: true });
writeFileSync(new URL('../../logs/ui-test.json', import.meta.url), JSON.stringify(out, null, 1));
console.log(bad ? `ui: ${bad} FAIL / ${n}` : `ui: ${n} kontrol tamam`);
process.exit(bad ? 1 : 0);
