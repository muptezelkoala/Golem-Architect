/**
 * HUD tab bar (R21, Aşama 18): five icon buttons (Harita, Çanta, Görevler, Codex, Yetenekler) at the bottom,
 * between the joystick and the skill buttons. Pure layout (no DOM): the bar sits in the free gap between the
 * widest-left control of the right cluster and the right edge of the joystick, about 30 % of the screen
 * width, every button >= 48 css px (dp) tall and wide.
 */
export type TabId = 'map' | 'inventory' | 'quests' | 'codex' | 'skills';
import { ICONS } from './icons';
/** Line icon of a tab (HUD bar and the window strip share them). */
export const tabIcon = (id: TabId): string => ICONS[('tab' + { map: 'Map', inventory: 'Bag', quests: 'Quest', codex: 'Codex', skills: 'Skill' }[id]) as 'tabMap'];
export const TABS: { id: TabId; label: string }[] = [
  { id: 'map', label: 'Harita' },
  { id: 'inventory', label: 'Çanta' },
  { id: 'quests', label: 'Görevler' },
  { id: 'codex', label: 'Codex' },
  { id: 'skills', label: 'Yetenekler' },
];
export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}
export const TAB_MIN = 48;
/** Share of the screen width the bar takes when the gap allows. */
export const TAB_WIDTH_SHARE = 0.3;
const PAD = 8;

/** A control (joystick / action button) as a square: centre + size. */
export const boxOf = (c: { x: number; y: number }, size: number): Rect => ({ x: c.x - size / 2, y: c.y - size / 2, w: size, h: size });

/**
 * Bar rectangle. `controls`: boxes of the joystick and of every action button (their current positions).
 * The free gap is measured on the bar's own row: left limit = right edge of the controls left of the screen
 * centre, right limit = left edge of the controls right of it. Bar width = min(30 % of the width, gap - 2 pad),
 * at least 5 × 48.
 */
export function tabBarRect(view: { w: number; h: number }, insets: { l: number; r: number; b: number }, controls: readonly Rect[]): Rect {
  const h = TAB_MIN + 8; // icon + a small label under it
  const y = view.h - insets.b - 10 - h;
  const row = { y, h };
  let left = insets.l, right = view.w - insets.r;
  const mid = view.w / 2;
  for (const c of controls) {
    if (c.y + c.h <= row.y || c.y >= row.y + row.h) continue; // not on the bar's row
    if (c.x + c.w / 2 < mid) left = Math.max(left, c.x + c.w);
    else right = Math.min(right, c.x);
  }
  const gap = right - left - 2 * PAD;
  const w = Math.max(TAB_MIN * TABS.length, Math.min(view.w * TAB_WIDTH_SHARE, gap));
  const cx = Math.min(Math.max((left + right) / 2, w / 2 + insets.l), view.w - insets.r - w / 2);
  return { x: Math.round(cx - w / 2), y: Math.round(y), w: Math.round(w), h };
}

export const overlaps = (a: Rect, b: Rect): boolean => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
