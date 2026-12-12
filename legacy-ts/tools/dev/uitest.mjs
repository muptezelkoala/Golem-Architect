// Real-browser UI check (Aşama 19): headless Chromium (playwright-core) against the dev server. Numbers only, no screenshots.
//   npm run test:ui        Needs playwright-core + a chromium (npx playwright-core install chromium-headless-shell) and,
//   on bare systems, the browser's shared libraries on LD_LIBRARY_PATH. Without a browser it prints "atlandı" and exits 0.
// Checks per viewport (16:10, 20:9, 16:9): every window is opaque (alpha 1, no gradient), covers the viewport, nothing of the
// world / HUD is hit inside it, the HUD is hidden, the tab strip is on its own row, fonts / contrast within limits, the inventory
// text-list order and preview canvas, HUD bars / badge / interact button, tab labels at 80/100/120 %, golem tint reset, save triggers, the main menu touch drag turns the golem, save cost.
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

  // --- Aşama 20: HUD bars, badge, gold, interact button
  const hb = await p.evaluate(() => {
    const r = (s) => { const e = document.querySelector(s); if (!e) return null; const b = e.getBoundingClientRect(); return { x: b.x, y: b.y, w: b.width, h: b.height, r: b.right, b: b.bottom }; };
    const cs = (s, k) => { const e = document.querySelector(s); return e ? getComputedStyle(e)[k] : ''; };
    return { hp: r('#hud .hp-bar'), xp: r('#hud .xp-bar'), lvl: r('#hud #xp .lvl'), gold: !!document.querySelector('#hud #gold'), fill: cs('#hud .xp-fill', 'backgroundImage'), xpColor: cs('#hud .xp-text', 'color'), xpFont: cs('#hud .xp-text', 'fontFamily') + cs('#hud .xp-text', 'fontWeight'), hpFont: cs('#hud .hp-text', 'fontFamily') + cs('#hud .hp-text', 'fontWeight'), hpColor: cs('#hud .hp-text', 'color') };
  });
  ok(Math.abs(hb.hp.w - hb.xp.w) < 0.6 && Math.abs(hb.hp.h - hb.xp.h) < 0.6, L(`XP çubuğu = can çubuğu boyutu (${hb.xp.w.toFixed(0)}×${hb.xp.h.toFixed(0)} / ${hb.hp.w.toFixed(0)}×${hb.hp.h.toFixed(0)})`));
  ok(Math.abs(hb.xp.x - hb.hp.x) < 0.6 && hb.xp.y - hb.hp.b >= -3.5 && hb.xp.y - hb.hp.b <= 1, L(`XP çubuğu can çubuğunun hemen altında, bitişik (aralık ${(hb.xp.y - hb.hp.b).toFixed(1)} px, hizalı)`));
  ok(hb.lvl.r <= hb.xp.x + 0.5 && hb.lvl.r <= hb.hp.x + 0.5 && hb.lvl.w <= 26, L(`seviye rozeti çubuklara binmiyor (sağ ${hb.lvl.r.toFixed(0)} ≤ çubuk sol ${hb.xp.x.toFixed(0)}), ${hb.lvl.w.toFixed(0)} px`));
  ok(!hb.gold, L('altın HUD\'da yok'));
  const rgbOf = (c) => (c.match(/[\d.]+/g) ?? []).map(Number);
  const fillRgb = rgbOf(hb.fill).slice(3, 6); // middle stop of the gradient
  ok(fillRgb.length === 3 && fillRgb[0] > 200 && fillRgb[1] > 90 && fillRgb[1] < 170 && fillRgb[2] < 60, L(`XP dolgusu turuncu (${hb.fill.slice(0, 40)}…)`));
  ok(rgbOf(hb.xpColor).slice(0, 3).join() === '255,255,255' && hb.xpFont === hb.hpFont && hb.xpColor === hb.hpColor, L('XP yazısı beyaz, can çubuğu yazısıyla aynı stil'));

  const clash = await p.evaluate(() => {
    const g = window.golem.game;
    g.hud.setInteract('Konuş');
    const r = (e) => { const b = e.getBoundingClientRect(); return { x: b.x, y: b.y, w: b.width, h: b.height }; };
    const it = r(document.querySelector('#btn-interact'));
    const others = [...document.querySelectorAll('#hud .act, #hud .joy-base, #tabbar, #btn-pause, #hud-tl')].filter((e) => e.getClientRects().length).map((e) => ({ n: e.id || e.className, ...r(e) }));
    const ov = (a, b) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
    const hit = others.filter((o) => ov(it, o)).map((o) => o.n);
    g.hud.setInteract(null);
    return { it, hit };
  });
  ok(clash.hit.length === 0 && clash.it.h <= 48, L(`etkileşim düğmesi küçük (${clash.it.w.toFixed(0)}×${clash.it.h.toFixed(0)}) ve sekme çubuğu / joystick / skill / rozetle çakışmıyor (${clash.hit.join(',') || 'yok'})`));

  // tab labels never cut: 80 % / 100 % / 120 % interface size
  for (const sc of [0.8, 1, 1.2]) {
    const lab = await p.evaluate((k) => {
      document.documentElement.style.setProperty('--ui-scale', String(k));
      return [...document.querySelectorAll('#tabbar button')].map((b) => {
        const sp = b.querySelector('span'), br = b.getBoundingClientRect(), sr = sp.getBoundingClientRect(), ic = b.querySelector('svg').getBoundingClientRect();
        return { t: sp.textContent, w: sr.width, bw: br.width, inside: sr.left >= br.left - 0.5 && sr.right <= br.right + 0.5, over: sp.scrollWidth > sp.clientWidth + 1, fs: parseFloat(getComputedStyle(sp).fontSize), icH: ic.height, bh: br.height, icTop: ic.top - br.top };
      });
    }, sc);
    const yet = lab.find((x) => x.t === 'Yetenekler');
    ok(lab.every((x) => x.inside && !x.over && x.fs >= 7) && !!yet, L(`sekme etiketleri taşmıyor/kesilmiyor, %${Math.round(sc * 100)} (Yetenekler ${yet.w.toFixed(0)}/${yet.bw.toFixed(0)} px, yazı ${yet.fs.toFixed(1)} px)`));
    if (sc === 1) ok(lab.every((x) => x.icH >= x.bh * 0.5 && x.icTop <= x.bh * 0.2), L(`ikon düğmenin üst yarısını dolduruyor (${lab[0].icH.toFixed(0)}/${lab[0].bh.toFixed(0)} px)`));
  }
  await p.evaluate(() => document.documentElement.style.setProperty('--ui-scale', '1'));

  // pink golem: a hit flash never outlives a paused frame (dt = 0): materials back to default
  const flash = await p.evaluate(() => {
    const g = window.golem.game, gm = g.renderer.views.player.golem;
    gm.flash();
    g.renderer.render(1, 0, g.playerId); // what a dialog / window frame does
    const vals = [...gm.mats.values()].map((m) => m.flash.value);
    return { n: vals.length, max: Math.max(0, ...vals) };
  });
  ok(flash.n > 0 && flash.max === 0, L(`diyalog/pencere karesinde golem malzemeleri varsayılan (flaş ${flash.max}, ${flash.n} malzeme)`));

  // saves: manual = chosen slot only, 5 manual slots, village entry -> auto, background -> auto
  const sv0 = await p.evaluate(() => {
    const g = window.golem.game;
    for (const k of Object.keys(localStorage)) if (k.startsWith('golem.save')) localStorage.removeItem(k);
    const api = g.slotApi();
    const manual = api.slots().filter((e) => e.id !== 'auto').length;
    api.saveTo('2');
    return { manual, keys: Object.keys(localStorage).filter((k) => k.startsWith('golem.save.slot')).sort() };
  });
  ok(sv0.manual === 5 && sv0.keys.join() === 'golem.save.slot.2', L(`elle kayıt: 5 yuva, yalnız seçilen yuva yazıldı (${sv0.keys.join(',')})`));
  const enter = await p.evaluate(async () => {
    const g = window.golem.game, pl = g.sim.world.get(g.playerId);
    const n0 = g.saveCount;
    pl.pos.x = 17; pl.pos.z = -17; // village centre (world.json village)
    await new Promise((r) => setTimeout(r, 900));
    const auto1 = localStorage.getItem('golem.save.slot.auto');
    const n1 = g.saveCount;
    pl.pos.x = 60; pl.pos.z = 60;
    await new Promise((r) => setTimeout(r, 600));
    pl.pos.x = 17; pl.pos.z = -17; // re-entry inside the cooldown
    await new Promise((r) => setTimeout(r, 900));
    return { n0, n1, n2: g.saveCount, auto: !!auto1, slot2Only: !!localStorage.getItem('golem.save.slot.2') };
  });
  ok(enter.auto && enter.n1 === enter.n0 + 1 && enter.slot2Only, L(`köye giriş otomatik yuvayı yazdı (kayıt ${enter.n0} → ${enter.n1}), elle yuva korundu`));
  ok(enter.n2 === enter.n1, L(`bekleme süresi içinde yeniden giriş tekrar yazmadı (${enter.n1} → ${enter.n2})`));
  const bg = await p.evaluate(async () => {
    const g = window.golem.game, n0 = g.saveCount;
    Object.defineProperty(document, 'hidden', { get: () => true, configurable: true });
    document.dispatchEvent(new Event('visibilitychange'));
    const n1 = g.saveCount;
    Object.defineProperty(document, 'hidden', { get: () => false, configurable: true });
    document.dispatchEvent(new Event('visibilitychange'));
    return { n0, n1 };
  });
  ok(bg.n1 === bg.n0 + 1, L(`arka plana geçiş otomatik yuvayı yazdı (${bg.n0} → ${bg.n1})`));
  await p.evaluate(() => { const g = window.golem.game; if (g.mode === 'paused') g.resume?.(); });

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
    const wl = await p.evaluate(() => [...document.querySelectorAll('#win-tabs button')].map((b) => { const sp = b.querySelector('span'), br = b.getBoundingClientRect(), sr = sp.getBoundingClientRect(), ic = b.querySelector('svg').getBoundingClientRect(); return { t: sp.textContent, ok: sr.left >= br.left - 0.5 && sr.right <= br.right + 0.5 && sp.scrollWidth <= sp.clientWidth + 1, ic: ic.height, bh: br.height }; }));
    ok(wl.length === 5 && wl.every((x) => x.ok && x.ic >= 14), L(`${tab}: pencere şeridi etiketleri taşmıyor, aynı ikonlar (simge ${wl[0].ic.toFixed(0)}/${wl[0].bh.toFixed(0)} px)`));
    ok(r.minFont >= 10.5 && r.maxFont <= 28, L(`${tab}: yazı boyutları ${r.minFont.toFixed(1)}–${r.maxFont.toFixed(1)} px`));
    ok(r.worst >= 4.5, L(`${tab}: en düşük kontrast ${r.worst.toFixed(2)} (${r.worstEl})`));
    if (tab === 'inventory') {
      const inv = await p.evaluate(() => {
        const rows = [...document.querySelectorAll('.inv-list .inv-row')].map((c) => ({ kind: c.dataset.kind, name: c.querySelector('.nm')?.textContent ?? '', ct: c.querySelector('.ct')?.textContent ?? '', h: c.getBoundingClientRect().height, dots: !!c.querySelector('.dots'), rarity: [...c.classList].find((k) => k.startsWith('rarity-')) ?? '', color: getComputedStyle(c.querySelector('.nm')).color }));
        const pv = window.golem.game.menus.preview;
        const q = (s) => document.querySelector(s)?.getBoundingClientRect();
        const left = q('.inv-left'), stage = q('.inv-stage'), slots = q('.inv-slots'), stats = q('.stat-sheet'), right = q('.inv-right'), det = q('.inv-detail'), gold = q('.inv-gold');
        return { rows, cells: document.querySelectorAll('.inv-grid, .inv-cat, .inv-cats').length, size: pv.size, open: pv.isOpen, openMs: window.golem.game.menus.lastOpenMs, slotCount: document.querySelectorAll('.inv-slots .inv-cell').length, stage, left, slots, stats, right, det, gold,
          scroll: getComputedStyle(document.querySelector('.inv-right')).overflowY, goldText: document.querySelector('.inv-gold').textContent, listIcons: document.querySelectorAll('.inv-list svg, .inv-list img').length };
      });
      const firstMat = inv.rows.findIndex((c) => c.kind === 'material');
      ok(inv.cells === 0 && inv.slotCount === 6, L('envanter: kategori sekmesi / ızgara yok, 6 uzuv slotu'));
      ok(inv.rows.length > 0 && inv.listIcons === 0 && inv.rows.every((c) => c.dots && /^×\d+$/.test(c.ct) && c.name.length > 0), L(`envanter: görselsiz metin listesi, "Ad ........ ×adet" (${inv.rows.length} satır)`));
      ok(firstMat > 0 && inv.rows.slice(firstMat).every((c) => c.kind === 'material') && inv.rows.slice(0, firstMat).every((c) => c.kind === 'limb'), L('envanter listesi: önce uzuvlar, sonra malzemeler'));
      const limbRow = inv.rows.find((c) => c.kind === 'limb' && c.rarity !== 'rarity-common');
      ok(inv.rows.every((c) => c.h >= 40) && inv.scroll === 'auto', L(`satır yüksekliği ≥ 40 (en az ${Math.min(...inv.rows.map((c) => c.h)).toFixed(0)}), liste kaydırılabilir`));
      ok(!limbRow || limbRow.color !== inv.rows.find((c) => c.kind === 'material').color, L('uzuv adı nadirlik rengiyle'));
      ok(inv.stage.height >= inv.left.height * 0.6 && inv.slots.height < inv.stage.height * 0.4 && inv.stats.left >= inv.stage.right - 1 && inv.stats.width < inv.left.width * 0.35, L(`büyük önizleme (${inv.stage.width.toFixed(0)}×${inv.stage.height.toFixed(0)} / sol ${inv.left.height.toFixed(0)}), slotlar altta küçük, statlar dar sütunda`));
      ok(/Yer\s*\d+\/100/.test(inv.goldText) && /Altın/.test(inv.goldText), L(`altta "${inv.goldText.replace(/\s+/g, ' ').trim()}"`));
      ok(inv.open && inv.size.w > 20 && inv.size.h > 20, L(`önizleme canvas ${inv.size.w}x${inv.size.h} > 0`));
      const a0 = await p.evaluate(() => window.golem.game.menus.preview.angle);
      const box = await p.evaluate(() => { const b = document.querySelector('.inv-preview-canvas').getBoundingClientRect(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 }; });
      await touch('touchStart', box.x, box.y);
      for (let i = 1; i <= 8; i++) await touch('touchMove', box.x + i * 15, box.y);
      await touch('touchEnd');
      const a1 = await p.evaluate(() => window.golem.game.menus.preview.angle);
      ok(a1 - a0 > 0.8, L(`önizleme sürükleyince döndü (+${(a1 - a0).toFixed(2)} rad)`));
      R.inventoryOpenMs = inv.openMs;
      // detail strip: fixed at the bottom, wraps, never overflows; limb: name, rarity, stats, Tak; material: name, amount, source, no stat row
      const det = async (kind) => {
        await p.evaluate((k) => document.querySelector(`.inv-list .inv-row[data-kind="${k}"]`)?.click(), kind);
        return p.evaluate(() => {
          const d = document.querySelector('.inv-detail'), b = d.getBoundingClientRect(), list = document.querySelector('.inv-right').getBoundingClientRect();
          return { text: d.textContent.replace(/\s+/g, ' ').trim(), stats: d.querySelectorAll('.pv-diff span').length, pv: !!d.querySelector('.pv-diff'), btn: !!d.querySelector('button'), over: d.scrollWidth > d.clientWidth + 1, below: b.top >= list.bottom - 0.5, inside: b.bottom <= innerHeight + 0.5 };
        });
      };
      const dl = await det('limb');
      ok(dl.stats > 0 && (dl.btn || /Takmak\/çıkarmak/.test(dl.text)) && !dl.over && dl.below && dl.inside, L(`uzuv detayı: ${dl.text.slice(0, 70)}…, Tak/Çıkar (oyun içinde yönlendirme) var, taşma yok, liste altında sabit`));
      const dm = await det('material');
      ok(!dm.pv && dm.stats === 0 && !/Stat yok/i.test(dm.text) && /×\d+/.test(dm.text) && /Kaynak/.test(dm.text) && !dm.over && dm.below, L(`malzeme detayı: stat satırı yok, "Stat yok" yok, adet + kaynak (${dm.text.slice(0, 60)})`));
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
