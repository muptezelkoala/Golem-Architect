// UI layout + multitouch check. Run with the dev server on :5173:
//   npx vite --port 5173 & node tests/ui-layout.cjs
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 800 }, hasTouch: true, isMobile: true });
  await ctx.addInitScript(() => { if (!localStorage.getItem('golem.settings.v1')) localStorage.setItem('golem.settings.v1', JSON.stringify({ quality: 'low', showStats: false })); });
  const p = await ctx.newPage();
  const ok = (c, m) => console.log(`${c ? 'ok  ' : 'FAIL'} ${m}`);
  await p.goto('http://localhost:5173/'); await p.waitForTimeout(4000);
  const cdp = await ctx.newCDPSession(p);
  const t = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
  const rect = (sel) => p.evaluate((s) => { const r = document.querySelector(s).getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2, w: r.width, l: r.left, t: r.top, r: r.right, b: r.bottom }; }, sel);

  // --- Edit mode: drag attack button far off-screen, must clamp inside the screen
  await p.locator('.screen.active [data-act="settings"], [data-screen="main"].active [data-act="settings"]').first().tap(); await p.waitForTimeout(400);
  await p.locator('[data-act="edit-ui"]').tap(); await p.waitForTimeout(500);
  const a0 = await rect('.act-attack');
  await t('touchStart', [{ x: a0.x, y: a0.y, id: 1 }]);
  for (let k = 1; k <= 5; k++) await t('touchMove', [{ x: a0.x + 2000 * k / 5, y: a0.y + 2000 * k / 5, id: 1 }]);
  await t('touchEnd', []); await p.waitForTimeout(200);
  const a1 = await rect('.act-attack');
  ok(a1.r <= 1280 - 11 && a1.b <= 800 - 11 && a1.x > a0.x - 1, `sürüklenen buton ekran içinde kaldı (sağ ${a1.r.toFixed(0)}/1280, alt ${a1.b.toFixed(0)}/800)`);
  // size slider on selected (attack)
  await p.evaluate(() => { const s = document.querySelector('.ue-size'); s.value = '200'; s.dispatchEvent(new Event('input')); s.dispatchEvent(new Event('change')); const o = document.querySelector('.ue-op'); o.value = '50'; o.dispatchEvent(new Event('input')); o.dispatchEvent(new Event('change')); });
  const a2 = await rect('.act-attack');
  ok(Math.abs(a2.w / a1.w - 2) < 0.05, `boyut %200 (${a1.w.toFixed(0)} -> ${a2.w.toFixed(0)} px)`);
  const saved = await p.evaluate(() => JSON.parse(localStorage.getItem('golem.ui-layout')));
  ok(saved.v === 1 && saved.items.attack.scale === 2 && saved.items.attack.opacity === 0.5, `kayıt sürümlü: ${JSON.stringify(saved).slice(0, 110)}`);
  // reload -> persisted
  await p.reload(); await p.waitForTimeout(4000);
  const a3 = await p.evaluate(() => { const e = document.querySelector('.act-attack'); return { w: parseFloat(e.style.width), x: parseFloat(e.style.left) }; });
  ok(Math.abs(a3.w - a2.w) < 1 && Math.abs(a3.x - a2.l) < 2, 'yeniden yüklemeden sonra yerleşim korundu');
  // reset
  await p.locator('.screen.active [data-act="settings"], [data-screen="main"].active [data-act="settings"]').first().tap(); await p.waitForTimeout(400);
  await p.locator('[data-act="edit-ui"]').tap(); await p.waitForTimeout(500);
  await p.getByText('Varsayılana dön').tap(); await p.waitForTimeout(300);
  const a4 = await rect('.act-attack');
  ok(Math.abs(a4.w - 116) < 2, `varsayılana dönüş (${a4.w.toFixed(0)} px)`);
  await p.getByText('Bitti').tap(); await p.waitForTimeout(300);
  const jw = await p.evaluate(() => parseFloat(document.querySelector('.joy-base').style.width));
  ok(Math.abs(jw / 800 - 0.31) < 0.01, `joystick varsayılan çap kısa kenarın %${(jw / 8).toFixed(0)}'i (eski %22)`);

  // --- Joystick side switch mirrors a custom position (and keeps other buttons / size)
  await p.evaluate(() => { localStorage.setItem('golem.ui-layout', JSON.stringify({ v: 1, items: { joystick: { x: 0.3, y: 0.6, scale: 1.2 }, attack: { x: 0.8, y: 0.7 } } })); });
  await p.reload(); await p.waitForTimeout(4000);
  await p.locator('.screen.active [data-act="settings"], [data-screen="main"].active [data-act="settings"]').first().tap(); await p.waitForTimeout(400);
  await p.locator('#joy-side [data-v="right"]').tap(); await p.waitForTimeout(400);
  const ly = await p.evaluate(() => JSON.parse(localStorage.getItem('golem.ui-layout')));
  ok(ly.items.joystick && Math.abs(ly.items.joystick.x - 0.7) < 1e-6 && ly.items.joystick.y === 0.6 && ly.items.joystick.scale === 1.2 && ly.items.attack.x === 0.8, `sol/sağ: özel konum aynalandı, sıfırlanmadı (${JSON.stringify(ly.items.joystick)})`);
  await p.locator('#joy-side [data-v="left"]').tap(); await p.waitForTimeout(300);
  await p.evaluate(() => localStorage.removeItem('golem.ui-layout'));
  await p.reload(); await p.waitForTimeout(4000);

  // --- Multitouch: hold joystick, tap skill1 with another finger
  await p.evaluate(() => document.querySelector('[data-act="back"]')?.click());
  await p.waitForTimeout(300);
  await p.locator('[data-act="play"]').tap(); await p.waitForTimeout(2500);
  await p.evaluate(() => { const g = window.golem.game; window.__cmds = []; const o = g.dispatch.bind(g); g.dispatch = (c) => { window.__cmds.push(c); return o(c); }; });
  const jb = await rect('.joy-base'); const s1 = await rect('.act-skill1');
  await t('touchStart', [{ x: jb.x, y: jb.y, id: 1 }]);
  await t('touchMove', [{ x: jb.x + jb.w * 0.6, y: jb.y, id: 1 }]);
  await p.waitForTimeout(300);
  await t('touchStart', [{ x: jb.x + jb.w * 0.6, y: jb.y, id: 1 }, { x: s1.x, y: s1.y, id: 2 }]);
  await p.waitForTimeout(400);
  await t('touchEnd', [{ x: jb.x + jb.w * 0.6, y: jb.y, id: 1 }]);
  await p.waitForTimeout(400);
  const cmds = await p.evaluate(() => window.__cmds);
  const moves = cmds.filter(c => c.type === 'MoveDir');
  ok(cmds.some(c => c.type === 'UseSkill' && c.slot === 0), 'joystik basılıyken skill 1 tetiklendi');
  ok(moves.length && moves[moves.length - 1].x !== 0 || moves.length && moves.some(c => c.x !== 0 || c.z !== 0), 'joystik skill sırasında da hareket komutu verdi');
  await t('touchEnd', []); await p.waitForTimeout(300);
  const last = (await p.evaluate(() => window.__cmds)).filter(c => c.type === 'MoveDir').pop();
  ok(last && last.x === 0 && last.z === 0, 'joystik bırakılınca hareket durdu');
  await b.close();
})();
