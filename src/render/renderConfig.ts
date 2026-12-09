/** Render-only parameters (src/data/render.json, Aşama 14): corpse draw budget, canopy cut-out. */
import renderJson from '../data/render.json';

export interface CorpseCfg {
  maxDrawn: number;
  visibleSec: number;
  sinkSec: number;
}
export interface CanopyCutCfg {
  radius: number;
  feather: number;
  minHeight: number;
  keep: number;
  /** Targets per quality level (Düşük, Orta, Yüksek), golem included. */
  targets: [number, number, number];
}
export const CORPSE = renderJson.corpse as CorpseCfg;
export const CANOPY = renderJson.canopyCut as CanopyCutCfg;

/**
 * Which corpses stay drawn: the `max` youngest (smallest age) of `ages`
 * (seconds since death, -1 = alive). Returns a flag per entry (true = hide).
 * Pure: tests check it; EntityViews calls it with reused arrays.
 */
export function corpseCap(ages: readonly number[], max: number, out: boolean[] = []): boolean[] {
  out.length = ages.length;
  let n = 0;
  for (let i = 0; i < ages.length; i++) {
    out[i] = false;
    if (ages[i] >= 0) n++;
  }
  // Hide the oldest until at most `max` remain (n is small: a handful of corpses).
  while (n > max) {
    let oi = -1;
    for (let i = 0; i < ages.length; i++) if (ages[i] >= 0 && !out[i] && (oi < 0 || ages[i] > ages[oi])) oi = i;
    out[oi] = true;
    n--;
  }
  return out;
}
