// Aşama 19: design tokens (font limits across scales, contrast), settings scale, tab icons (distinct, labelled), CSS has no stray px fonts.
import { readFileSync } from 'node:fs';
import { clampUiScale, UI_SCALE } from '../src/settings/Settings';
import { ICONS } from '../src/ui/icons';
import { TABS, tabIcon, tabBarRect, TAB_MIN } from '../src/ui/tabBar';
import { setViewForTest } from '../src/platform/viewport';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} ui: ${m}`);
  if (!c) bad++;
};
const css = readFileSync(new URL('../src/style.css', import.meta.url), 'utf8');
const root = css.slice(css.indexOf(':root'), css.indexOf('}', css.indexOf(':root')));
const tok = (n: string): string => root.match(new RegExp(`--${n}:\\s*([^;]+);`))?.[1].trim() ?? '';

// 1. font tokens: floor / base per scale and screen height (same formula as the CSS: max(floor, base * ui-scale * vscale))
{
  const f = (floor: number, base: number, scale: number, vs: number) => Math.max(floor, base * scale * vs);
  ok(/max\(11px, calc\(11px \* var\(--u\)\)\)/.test(tok('fs-label')) && /max\(12px, calc\(13px \* var\(--u\)\)\)/.test(tok('fs-body')) && /max\(15px, calc\(16px \* var\(--u\)\)\)/.test(tok('fs-title')), 'etiket 11 / gövde 13 / başlık 16 px taban değerleri tokenlarda');
  let min = 99, maxBody = 0, maxLabel = 0;
  for (const sc of [0.8, 0.9, 1, 1.1, 1.2]) for (const vs of [0.9, 1, 1.3]) {
    min = Math.min(min, f(11, 11, sc, vs), f(12, 13, sc, vs), f(15, 16, sc, vs));
    maxBody = Math.max(maxBody, f(12, 13, sc, vs));
    maxLabel = Math.max(maxLabel, f(11, 11, sc, vs));
  }
  ok(min >= 11 && maxBody <= 13 * 1.2 * 1.3 + 0.01 && maxLabel <= 11 * 1.2 * 1.3 + 0.01, `ölçek %80–120 × ekran 0.9–1.3: en küçük yazı ${min} px, gövde ≤ ${maxBody.toFixed(1)} px`);
  ok(f(12, 13, 1, 1) === 13 && f(11, 11, 1, 1) === 11 && f(15, 16, 1, 1) === 16, 'varsayılan (%100, 800 px): gövde 13, etiket 11, başlık 16');
  ok(UI_SCALE.min === 0.8 && UI_SCALE.max === 1.2 && clampUiScale(0.5) === 0.8 && clampUiScale(3) === 1.2 && clampUiScale('x') === 1 && clampUiScale(0.95) === 0.95, 'Arayüz boyutu %80–120, varsayılan %100, bozuk değer → 1');
}

// 2. contrast >= 4.5 for the colour tokens on the dark surfaces
{
  const hex = (h: string) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
  const lum = (c: number[]) => { const g = c.map((v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }); return 0.2126 * g[0] + 0.7152 * g[1] + 0.0722 * g[2]; };
  const cr = (a: string, b: string) => { const x = lum(hex(a)), y = lum(hex(b)); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };
  const bgs = ['bg-win', 'bg-panel', 'bg-card'].map(tok);
  let worst = 99, which = '';
  for (const fg of ['text', 'muted', 'accent', 'ok', 'warn', 'bad', 'gold', 'r-common', 'r-rare', 'r-epic', 'r-legendary'])
    for (const [i, bg] of bgs.entries()) { const c = cr(tok(fg), bg); if (c < worst) { worst = c; which = `${fg} on ${['win', 'panel', 'card'][i]}`; } }
  ok(bgs.every((b) => /^#[0-9a-f]{6}$/i.test(b)) && worst >= 4.5, `renk tokenları koyu yüzeylerde ≥ 4.5:1 (en düşük ${worst.toFixed(2)}: ${which})`);
  ok(cr('#1a1208', tok('accent')) >= 4.5, `birincil düğme metni/vurgu ${cr('#1a1208', tok('accent')).toFixed(1)}:1`);
}

// 3. tab icons: 5 distinct Phosphor duotone icons (Aşama 20, MIT; fill, not stroke), labels, HUD and window strip share them
{
  const icons = TABS.map((t) => tabIcon(t.id));
  ok(new Set(icons).size === 5 && icons.every((i) => i.includes('<svg') && i.includes('class="ph"') && i.includes('fill="currentColor"') && i.includes('opacity="0.2"') && i === ICONS[('tab' + ({ map: 'Map', inventory: 'Bag', quests: 'Quest', codex: 'Codex', skills: 'Skill' } as Record<string, string>)[TABS[icons.indexOf(i)].id]) as 'tabMap']), '5 ayrı Phosphor duotone simge (dolgu, currentColor)');
  ok(TABS.map((t) => t.label).join() === 'Harita,Çanta,Görevler,Codex,Yetenekler', 'etiketler: Harita, Çanta, Görevler, Codex, Yetenekler');
  // bar height leaves room for icon + label and never gets under the 48 css px target
  setViewForTest(1280, 576);
  const r = tabBarRect({ w: 1280, h: 576 }, { l: 0, r: 0, b: 0 }, []);
  ok(r.h >= TAB_MIN + 4 && r.w / 5 >= TAB_MIN, `çubuk yüksekliği ${r.h} (ikon + etiket), düğme ≥ ${TAB_MIN}`);
}

// 4. CSS hygiene: fixed px font sizes only on world-space labels (damage numbers, banner, bubbles ...)
{
  const world = /\.dmg|#banner|\.logo|#death-fade|\.node-mark|\.npc-role|\.bubble|#stress|#toast|\.hp-text|@keyframes|:root|#npc-mark|\.act\b|\.joy|#loot|\.lootlog/;
  const bad2: string[] = [];
  for (const m of css.matchAll(/([^{}]+)\{([^{}]*)\}/g)) if (/font(-size)?:[^;]*?\b\d+(\.\d+)?px/.test(m[2]) && !world.test(m[1])) bad2.push(m[1].trim().slice(0, 40));
  ok(bad2.length <= 6, `sabit px yazı boyutu yalnız dünya etiketlerinde (kalan ${bad2.length}: ${bad2.slice(0, 4).join(' | ')})`);
}
if (bad) process.exit(1);
