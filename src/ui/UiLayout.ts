import type { Settings } from '../settings/Settings';

export type UiId = 'joystick' | 'attack' | 'skill1' | 'skill2' | 'skill3' | 'skill4' | 'dodge';
export const UI_IDS: UiId[] = ['joystick', 'attack', 'skill1', 'skill2', 'skill3', 'skill4', 'dodge'];
export const UI_NAMES: Record<UiId, string> = {
  joystick: 'Joystick',
  attack: 'Saldırı',
  skill1: 'Skill 1',
  skill2: 'Skill 2',
  skill3: 'Skill 3',
  skill4: 'Skill 4',
  dodge: 'Dodge',
};

/** User tweak of one element. x/y = centre as a fraction of the viewport (absent = default spot). */
export interface UiItem {
  x?: number;
  y?: number;
  /** Size multiplier on the nominal size, 0.6–2.0. */
  scale?: number;
  /** 0.2–1. */
  opacity?: number;
}

/** Persisted format. Bump `v` and add a migration in `load` when it changes. */
interface SavedLayout {
  v: 1;
  items: Partial<Record<UiId, UiItem>>;
}

export const SCALE_MIN = 0.6;
export const SCALE_MAX = 2;
export const OPACITY_MIN = 0.2;
const KEY = 'golem.ui-layout';
const MARGIN = 12;

/** Joystick base diameter as a fraction of the short screen side, per preset. */
export const JOY_SIZE_FACTOR = { small: 0.22, medium: 0.31, large: 0.38 } as const;

/** Nominal px size and default centre offset (from right / bottom edge, before safe areas) of the buttons. */
const ACTION_DEFAULTS: Record<Exclude<UiId, 'joystick'>, { size: number; right: number; bottom: number }> = {
  attack: { size: 116, right: 80, bottom: 80 },
  skill1: { size: 72, right: 204, bottom: 62 },
  skill2: { size: 72, right: 188, bottom: 160 },
  skill3: { size: 72, right: 124, bottom: 226 },
  skill4: { size: 72, right: 36, bottom: 236 },
  dodge: { size: 80, right: 306, bottom: 70 },
};

interface Entry {
  el: HTMLElement;
  onSize?: (px: number) => void;
}

/**
 * Positions, sizes and opacities every on-screen control from one place:
 * defaults + the user's saved tweaks, always clamped inside the safe area.
 */
export class UiLayout {
  private entries = new Map<UiId, Entry>();
  private items: Partial<Record<UiId, UiItem>> = {};
  private probe: HTMLElement;

  constructor(private readonly settings: Pick<Settings, 'joystickSide' | 'joystickSize'>) {
    this.load();
    // Safe-area insets can only be read through a real element.
    this.probe = document.createElement('div');
    this.probe.style.cssText =
      'position:fixed;visibility:hidden;pointer-events:none;left:0;top:0;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
    document.body.appendChild(this.probe);
    window.addEventListener('resize', () => this.apply());
  }

  register(id: UiId, el: HTMLElement, onSize?: (px: number) => void): void {
    this.entries.set(id, { el, onSize });
    this.apply();
  }

  item(id: UiId): Required<Pick<UiItem, 'scale' | 'opacity'>> & UiItem {
    const it = this.items[id] ?? {};
    return { ...it, scale: it.scale ?? 1, opacity: it.opacity ?? 1 };
  }

  patch(id: UiId, p: UiItem): void {
    const it = { ...(this.items[id] ?? {}), ...p };
    if (it.scale !== undefined) it.scale = Math.min(SCALE_MAX, Math.max(SCALE_MIN, it.scale));
    if (it.opacity !== undefined) it.opacity = Math.min(1, Math.max(OPACITY_MIN, it.opacity));
    this.items[id] = it;
    this.apply();
  }

  /** Mirror a custom position horizontally (joystick side switch). Default positions follow the setting on their own. Size/opacity untouched. */
  mirrorX(id: UiId): void {
    const it = this.items[id];
    if (!it || it.x === undefined) return;
    it.x = 1 - it.x;
    this.apply();
    this.save();
  }

  resetAll(): void {
    this.items = {};
    this.apply();
    this.save();
  }

  private insets() {
    const cs = getComputedStyle(this.probe);
    return { t: parseFloat(cs.paddingTop) || 0, r: parseFloat(cs.paddingRight) || 0, b: parseFloat(cs.paddingBottom) || 0, l: parseFloat(cs.paddingLeft) || 0 };
  }

  /** Current size in px (nominal x user scale). */
  size(id: UiId): number {
    const W = window.innerWidth, H = window.innerHeight;
    const short = Math.min(W, H);
    const nominal =
      id === 'joystick'
        ? short * (JOY_SIZE_FACTOR[this.settings.joystickSize] ?? JOY_SIZE_FACTOR.medium)
        : ACTION_DEFAULTS[id].size * (H <= 420 ? 0.8 : 1);
    return Math.round(nominal * this.item(id).scale);
  }

  /** Centre in px, clamped so the whole element stays on screen and clear of notch / nav bar. */
  center(id: UiId): { x: number; y: number } {
    const W = window.innerWidth, H = window.innerHeight;
    const short = Math.min(W, H);
    const sa = this.insets();
    const size = this.size(id);
    const it = this.items[id];
    let x: number, y: number;
    if (it?.x !== undefined && it?.y !== undefined) {
      x = it.x * W;
      y = it.y * H;
    } else if (id === 'joystick') {
      const gap = Math.max(16, short * 0.04);
      const nominal = this.size(id);
      x = this.settings.joystickSide === 'right' ? W - sa.r - gap - nominal / 2 : sa.l + gap + nominal / 2;
      y = H - sa.b - gap - nominal / 2;
    } else {
      const k = H <= 420 ? 0.8 : 1;
      const d = ACTION_DEFAULTS[id];
      // Old cluster: a 360x290 box 16px from the bottom-right corner (scaled from that corner).
      x = W - sa.r - (16 + d.right * k);
      y = H - sa.b - (16 + d.bottom * k);
    }
    const h = size / 2;
    const lo = (a: number, b: number) => (a > b ? (a + b) / 2 : a);
    const hi = (a: number, b: number) => (a > b ? (a + b) / 2 : b);
    const minX = sa.l + MARGIN + h, maxX = W - sa.r - MARGIN - h;
    const minY = sa.t + MARGIN + h, maxY = H - sa.b - MARGIN - h;
    x = Math.min(hi(minX, maxX), Math.max(lo(minX, maxX), x));
    y = Math.min(hi(minY, maxY), Math.max(lo(minY, maxY), y));
    return { x, y };
  }

  apply(): void {
    for (const [id, e] of this.entries) {
      const size = this.size(id);
      const c = this.center(id);
      const s = e.el.style;
      s.width = s.height = `${size}px`;
      s.left = `${Math.round(c.x - size / 2)}px`;
      s.top = `${Math.round(c.y - size / 2)}px`;
      s.right = s.bottom = 'auto';
      s.setProperty('--ui-opacity', String(this.item(id).opacity));
      e.onSize?.(size);
    }
  }

  /** Store the dragged centre (already clamped by `center`). */
  moveTo(id: UiId, px: number, py: number): void {
    this.items[id] = { ...(this.items[id] ?? {}), x: px / window.innerWidth, y: py / window.innerHeight };
    const c = this.center(id);
    this.items[id]!.x = c.x / window.innerWidth;
    this.items[id]!.y = c.y / window.innerHeight;
    this.apply();
  }

  save(): void {
    try {
      const data: SavedLayout = { v: 1, items: this.items };
      localStorage.setItem(KEY, JSON.stringify(data));
    } catch {
      /* ignore */
    }
  }

  private load(): void {
    try {
      const raw = localStorage.getItem(KEY);
      if (!raw) return;
      const d = JSON.parse(raw) as { v?: number; items?: Partial<Record<UiId, UiItem>> };
      if (d.v !== 1 || !d.items) return; // unknown version: fall back to defaults
      for (const id of UI_IDS) {
        const it = d.items[id];
        if (!it || typeof it !== 'object') continue;
        const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : undefined);
        const x = num(it.x), y = num(it.y), scale = num(it.scale), opacity = num(it.opacity);
        this.items[id] = {
          ...(x !== undefined && y !== undefined ? { x, y } : {}),
          ...(scale !== undefined ? { scale: Math.min(SCALE_MAX, Math.max(SCALE_MIN, scale)) } : {}),
          ...(opacity !== undefined ? { opacity: Math.min(1, Math.max(OPACITY_MIN, opacity)) } : {}),
        };
      }
    } catch {
      /* corrupt: defaults */
    }
  }
}
