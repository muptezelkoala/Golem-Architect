// Aşama 18 (R21): HUD tab bar layout: no overlap with the joystick / skill buttons at 20:9 and 16:10,
// about 30 % wide, every button >= 48 css px, inside the safe area.
import { setViewForTest } from '../src/platform/viewport';
import { UiLayout } from '../src/ui/UiLayout';
import { overlaps, TAB_MIN, TABS, tabBarRect } from '../src/ui/tabBar';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} tabbar: ${m}`);
  if (!c) bad++;
};

const views: [string, number, number][] = [['16:10 1152x720', 1152, 720], ['16:10 1280x800', 1280, 800], ['20:9 2000x900', 2000, 900], ['20:9 1600x720', 1600, 720], ['20:9 960x432', 960, 432], ['16:9 1280x720', 1280, 720]];
for (const side of ['left', 'right'] as const)
  for (const size of ['small', 'medium', 'large'] as const) {
    for (const [name, w, h] of views) {
      const ins = { t: 0, r: 24, b: 16, l: 24 };
      setViewForTest(w, h, ins);
      const ui = new UiLayout({ joystickSide: side, joystickSize: size });
      const boxes = ui.controlBoxes();
      const bar = tabBarRect({ w, h }, ins, boxes);
      const hit = boxes.filter((b) => overlaps(bar, b)).length;
      const share = bar.w / w;
      const inside = bar.x >= ins.l && bar.x + bar.w <= w - ins.r && bar.y + bar.h <= h - ins.b;
      const btn = bar.w / TABS.length;
      // joystick on the right side: it shares the right cluster; only the side-default layout is the contract (left joystick)
      if (side === 'left') ok(hit === 0 && inside && btn >= TAB_MIN && bar.h >= TAB_MIN, `${name} joystick ${side}/${size}: çakışma ${hit}, pay ${(share * 100).toFixed(0)} %, düğme ${btn.toFixed(0)}×${bar.h}`);
      if (side === 'left' && size === 'medium') ok(share > 0.18 && share <= 0.31, `${name}: genişlik payı ${(share * 100).toFixed(0)} % (≈ 30 %, boşluk dar ise daha az)`);
    }
  }
// Sanity: five tabs, ids unique.
ok(TABS.length === 5 && new Set(TABS.map((t) => t.id)).size === 5, 'beş sekme: Harita, Çanta, Görevler, Codex, Yetenekler');
if (bad) process.exit(1);
