/**
 * Inline SVG icons (no image files, crisp at any DPI, recolor via CSS).
 * Stroke/fill use currentColor.
 */
const svg = (body: string) =>
  `<svg viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">${body}</svg>`;

export const ICONS = {
  /** Back arrow (window headers). */
  back: svg(`<path d="M38 24 H11 M21 13 L10 24 21 35"/>`),
  /** Big stone fist smashing (basic attack). */
  attack: svg(
    `<path d="M14 30 L10 38 M34 30 L38 38" opacity=".55"/>
     <path d="M12 12 h18 l6 6 v10 l-6 6 h-14 l-4 -4 z" fill="currentColor" fill-opacity=".25"/>
     <path d="M18 12 v8 M24 12 v8 M30 13 v7"/>`,
  ),
  /** Ground slam: impact + shock rings. */
  slam: svg(
    `<path d="M17 6 h14 v12 l-3 4 h-8 l-3 -4 z" fill="currentColor" fill-opacity=".25"/>
     <path d="M24 22 v6"/>
     <ellipse cx="24" cy="36" rx="8" ry="3"/>
     <ellipse cx="24" cy="36" rx="17" ry="7" opacity=".55"/>
     <path d="M8 26 l4 4 M40 26 l-4 4" opacity=".7"/>`,
  ),
  /** Dash: motion streaks + chevrons. */
  dodge: svg(
    `<path d="M20 14 l10 10 -10 10" />
     <path d="M30 14 l10 10 -10 10" />
     <path d="M6 18 h9 M4 24 h12 M6 30 h9" opacity=".6"/>`,
  ),
  /** Rune burst (future skill). */
  rune: svg(
    `<path d="M24 6 L38 24 L24 42 L10 24 Z" fill="currentColor" fill-opacity=".2"/>
     <path d="M24 14 v20 M18 20 l12 8 M30 20 l-12 8"/>`,
  ),
  /** Stone shield (future skill). */
  shield: svg(
    `<path d="M24 6 l14 5 v11 c0 10 -6 16 -14 20 c-8 -4 -14 -10 -14 -20 v-11 z" fill="currentColor" fill-opacity=".2"/>
     <path d="M17 22 l5 5 9 -10"/>`,
  ),
  /** Fire/core overload (future skill). */
  core: svg(
    `<path d="M24 6 c6 8 12 12 12 21 a12 12 0 0 1 -24 0 c0 -6 4 -9 6 -13 c1 4 3 6 5 6 c0 -5 -1 -9 1 -14 z" fill="currentColor" fill-opacity=".25"/>
     <circle cx="24" cy="30" r="4"/>`,
  ),
  /** Stone dust cloud (Taş Tozu). */
  dust: svg(
    `<path d="M10 30 a7 7 0 0 1 6 -11 a9 9 0 0 1 17 -1 a7 7 0 0 1 5 12 z" fill="currentColor" fill-opacity=".25"/>
     <circle cx="14" cy="37" r="1.5" fill="currentColor"/><circle cx="24" cy="39" r="1.5" fill="currentColor"/><circle cx="34" cy="37" r="1.5" fill="currentColor"/>`,
  ),
  /** Head strike: stone head + cone (Kafa Darbesi). */
  head: svg(
    `<rect x="8" y="16" width="14" height="16" rx="4" fill="currentColor" fill-opacity=".25"/>
     <path d="M26 24 L40 14 M26 24 L42 24 M26 24 L40 34" opacity=".75"/>`,
  ),
  /** Earthquake: cracked ground (Deprem). */
  quake: svg(
    `<path d="M6 30 h36" opacity=".55"/>
     <path d="M24 30 l-3 5 3 3 -2 5 M24 30 l5 4 -2 4 4 4 M24 30 l-8 3 -3 5" />
     <path d="M12 22 l4 -4 4 4 4 -4 4 4 4 -4 4 4" opacity=".7"/>`,
  ),
  lock: svg(`<rect x="13" y="22" width="22" height="16" rx="3"/><path d="M17 22 v-5 a7 7 0 0 1 14 0 v5"/>`),
  tabMap: svg(`<path d="M6 11 l12 -4 12 4 12 -4 v30 l-12 4 -12 -4 -12 4 z"/><path d="M18 7 v30 M30 11 v30"/>`),
  tabBag: svg(`<path d="M15 19 a9 9 0 0 1 18 0"/><path d="M12 19 h24 a2 2 0 0 1 2 2 v17 a3 3 0 0 1 -3 3 h-22 a3 3 0 0 1 -3 -3 v-17 a2 2 0 0 1 2 -2 z"/><path d="M18 31 h12 v8 h-12 z M20 8 v-2 h8 v2"/>`),
  tabQuest: svg(`<circle cx="24" cy="24" r="17"/><path d="M24 14 v13"/><path d="M24 33.5 v.5" stroke-width="4.5"/>`),
  tabCodex: svg(`<path d="M10 22 a14 14 0 0 1 28 0 v5 a4 4 0 0 1 -4 4 v7 h-20 v-7 a4 4 0 0 1 -4 -4 z"/><circle cx="18" cy="24" r="3"/><circle cx="30" cy="24" r="3"/><path d="M20 38 v-5 M24 38 v-5 M28 38 v-5"/>`),
  tabSkill: svg(`<path d="M28 5 L12 27 h11 l-3 16 17 -23 h-12 z" fill="currentColor" fill-opacity=".2"/>`),
  pause: svg(`<path d="M17 12 v24 M31 12 v24" stroke-width="5"/>`),
  heart: svg(`<path d="M24 40 C10 30 6 22 10 15 a8 8 0 0 1 14 0 a8 8 0 0 1 14 0 c4 7 0 15 -14 25 z" fill="currentColor"/>`),
  skull: svg(`<path d="M12 22 a12 12 0 0 1 24 0 v6 l-4 3 v5 h-16 v-5 l-4 -3 z" fill="currentColor" fill-opacity=".25"/><circle cx="19" cy="24" r="3"/><circle cx="29" cy="24" r="3"/>`),
};

export type IconId = keyof typeof ICONS;

/** Slot glyphs for the character screen. */
export const SLOT_ICONS: Record<string, string> = {
  head: svg(`<path d="M14 30 v-10 a10 10 0 0 1 20 0 v10 l-4 4 h-12 z" fill="currentColor" fill-opacity=".2"/><path d="M18 24 h12"/>`),
  chest: svg(`<path d="M10 14 l8 -4 h12 l8 4 v14 l-6 10 h-16 l-6 -10 z" fill="currentColor" fill-opacity=".2"/><path d="M24 20 l4 4 -4 4 -4 -4 z"/>`),
  arm_l: svg(`<path d="M30 8 l-6 14 l2 12 l-6 6" /><rect x="14" y="34" width="12" height="9" rx="2" fill="currentColor" fill-opacity=".25"/>`),
  arm_r: svg(`<path d="M18 8 l6 14 l-2 12 l6 6" /><rect x="22" y="34" width="12" height="9" rx="2" fill="currentColor" fill-opacity=".25"/>`),
  leg_l: svg(`<path d="M28 6 v18 l-4 12 h-10" /><path d="M14 40 h14" />`),
  leg_r: svg(`<path d="M20 6 v18 l4 12 h10" /><path d="M20 40 h14" />`),
};

/** Inventory material glyphs (Aşama 18): simple drawn symbols per material id, plus the gold coin. */
export const MATERIAL_GLYPHS: Record<string, string> = {
  wood: svg(`<path d="M8 16 h28 a4 4 0 0 1 0 16 h-28 z"/><circle cx="36" cy="24" r="8" fill="currentColor" fill-opacity=".25"/><circle cx="36" cy="24" r="3"/><path d="M12 22 h14 M12 27 h10"/>`),
  stone: svg(`<path d="M8 32 l5 -14 12 -6 12 7 4 13 -8 6 h-17 z" fill="currentColor" fill-opacity=".22"/><path d="M13 18 l8 6 16 -5 M21 24 l-2 14"/>`),
  iron: svg(`<path d="M10 30 l6 -12 h20 l6 12 z" fill="currentColor" fill-opacity=".3"/><path d="M10 30 v6 h32 v-6 M16 18 l-4 12 M36 18 l4 12"/>`),
  leather: svg(`<path d="M10 14 l6 -4 8 4 8 -4 6 4 -2 10 4 6 -6 8 h-20 l-6 -8 4 -6 z" fill="currentColor" fill-opacity=".25"/><path d="M18 22 l4 3 4 -3 M20 32 h8" stroke-dasharray="2 3"/>`),
  bone: svg(`<path d="M12 12 a4 4 0 1 1 6 4 l16 16 a4 4 0 1 1 -2 6 a4 4 0 1 1 -6 -2 l-16 -16 a4 4 0 1 1 2 -8 z" fill="currentColor" fill-opacity=".25"/>`),
  cloth: svg(`<path d="M8 14 q8 -6 16 0 t16 0 v20 q-8 6 -16 0 t-16 0 z" fill="currentColor" fill-opacity=".25"/><path d="M8 24 q8 -6 16 0 t16 0"/>`),
  gold: svg(`<circle cx="24" cy="24" r="14" fill="currentColor" fill-opacity=".3"/><circle cx="24" cy="24" r="9"/><path d="M24 18 v12 M20 21 h6 a2 2 0 0 1 0 4 h-6"/>`),
};
