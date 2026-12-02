export type Quality = 'low' | 'medium' | 'high';

export interface Settings {
  quality: Quality;
  showStats: boolean;
}

const KEY = 'golem.settings.v1';
const DEFAULTS: Settings = { quality: 'medium', showStats: true };

export function loadSettings(): Settings {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) return { ...DEFAULTS, ...JSON.parse(raw) };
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
  low: { maxPixelRatio: 0.75, shadows: false, shadowMapSize: 0, propDensity: 0.5, particleDensity: 0.35, fxLevel: 0, shake: 0.6 },
  medium: { maxPixelRatio: 1.25, shadows: false, shadowMapSize: 0, propDensity: 0.8, particleDensity: 0.7, fxLevel: 1, shake: 1 },
  high: { maxPixelRatio: 2, shadows: true, shadowMapSize: 1024, propDensity: 1, particleDensity: 1, fxLevel: 2, shake: 1 },
};
