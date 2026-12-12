export type Quality = 'low' | 'medium' | 'high';

export type JoystickSide = 'left' | 'right';
export type JoystickSize = 'small' | 'medium' | 'large';

export interface Settings {
  joystickSide: JoystickSide;
  joystickSize: JoystickSize;
  quality: Quality;
  showStats: boolean;
  /** Render at most 30 FPS (cooler device, steadier on weak phones). */
  fps30: boolean;
  /** Lower the render resolution when the frame rate drops, raise it again when there is headroom. */
  dynRes: boolean;
  /** Arayüz boyutu (Aşama 19): 0.8–1.2, 1 = varsayılan küçük ölçek. */
  uiScale: number;
}

const KEY = 'golem.settings.v1';
const DEFAULTS: Settings = { quality: 'medium', showStats: false, fps30: false, dynRes: true, uiScale: 1, joystickSide: 'left', joystickSize: 'medium' };

export const UI_SCALE = { min: 0.8, max: 1.2, step: 0.05 };
export const clampUiScale = (v: unknown): number => (typeof v === 'number' && Number.isFinite(v) ? Math.round(Math.max(UI_SCALE.min, Math.min(UI_SCALE.max, v)) * 100) / 100 : 1);
/** Writes the --ui-scale design variable (style.css :root): every font size / spacing follows it. */
export function applyUiScale(v: number): void {
  if (typeof document !== 'undefined') document.documentElement.style.setProperty('--ui-scale', String(clampUiScale(v)));
}

export function loadSettings(): Settings {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) {
      const o = { ...DEFAULTS, ...JSON.parse(raw) } as Settings;
      o.uiScale = clampUiScale(o.uiScale);
      return o;
    }
  } catch {
    /* ignore: private mode / blocked storage */
  }
  return { ...DEFAULTS };
}

export function saveSettings(s: Settings): void {
  try {
    localStorage.setItem(KEY, JSON.stringify(s));
  } catch {
    /* ignore */
  }
}

export interface QualityProfile {
  maxPixelRatio: number;
  shadows: boolean;
  shadowMapSize: number;
  /** Ground grid cells per 16 u chunk side (terrain smoothness). */
  terrainSegs: number;
  /** Scenery amount multiplier. */
  propDensity: number;
  /** Fraction of requested particles actually spawned. */
  particleDensity: number;
  /** 0 = low (minimal effects), 1 = medium, 2 = high. */
  fxLevel: number;
  /** Screen shake multiplier. */
  shake: number;
}

export const QUALITY_PROFILES: Record<Quality, QualityProfile> = {
  // Low targets weak phones: small render resolution, no cloud shadows, simpler shaders.
  low: { maxPixelRatio: 0.7, shadows: false, shadowMapSize: 0, terrainSegs: 16, propDensity: 0.32, particleDensity: 0.3, fxLevel: 0, shake: 0.6 },
  medium: { maxPixelRatio: 1.25, shadows: false, shadowMapSize: 0, terrainSegs: 20, propDensity: 0.8, particleDensity: 0.7, fxLevel: 1, shake: 1 },
  high: { maxPixelRatio: 2, shadows: true, shadowMapSize: 1024, terrainSegs: 20, propDensity: 1, particleDensity: 1, fxLevel: 2, shake: 1 },
};
