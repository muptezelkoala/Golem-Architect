/**
 * Speech bubbles (R2/R3, Aşama 15), pure: which speakers show which line now.
 * Data: src/data/bubbles.json. Deterministic: the line is a hash of the
 * speaker's index and its cycle number (no RNG); speakers take turns (each one
 * is shifted in its cycle). Shown only within a radius of the golem, nearest
 * first, at most `maxShown`. invaded: only the help line over NPCs waiting
 * outside (seen from far away: helpRadius); later states: everyone, thanks /
 * repair / repaired lines (thanksRadius).
 */
import bubblesJson from '../data/bubbles.json';
import type { VillageProgress } from '../sim/data';
import type { Placed } from './villagers';

export interface BubblesData {
  maxShown: number;
  helpRadius: number;
  thanksRadius: number;
  cycleSec: number;
  showSec: number;
  heightAboveGround: number;
  lines: { help: string[]; thanks: string[]; repairing: string[]; repaired: string[] };
}
export const BUBBLES = bubblesJson as unknown as BubblesData;

export interface Bubble {
  key: string;
  text: string;
  x: number;
  z: number;
  /** Distance to the golem (sort key). */
  d: number;
}

const hash = (a: number, b: number): number => {
  let h = Math.imul(a + 1, 0x9e3779b1) ^ Math.imul(b + 7, 0x85ebca6b);
  h ^= h >>> 15;
  h = Math.imul(h, 0x2c1b3c6d);
  return (h ^ (h >>> 13)) >>> 0;
};

/** Line category for a village state. */
export function bubbleLines(state: VillageProgress, d: BubblesData = BUBBLES): string[] {
  return state === 'invaded' ? d.lines.help : state === 'cleared' ? d.lines.thanks : state === 'repairing' ? [...d.lines.repairing, ...d.lines.thanks] : d.lines.repaired;
}

/** Bubbles to show at `timeSec` for the golem at (gx, gz). */
export function pickBubbles(people: readonly Placed[], state: VillageProgress, gx: number, gz: number, timeSec: number, d: BubblesData = BUBBLES): Bubble[] {
  const lines = bubbleLines(state, d);
  const r = state === 'invaded' ? d.helpRadius : d.thanksRadius;
  const out: Bubble[] = [];
  if (!lines.length) return out;
  people.forEach((p, i) => {
    if (!p.visible) return;
    if (state === 'invaded' && !p.key.startsWith('npc:')) return; // villagers are inside their houses
    const dist = Math.hypot(p.x - gx, p.z - gz);
    if (dist > r) return;
    const t = timeSec + i * d.cycleSec * 0.37;
    const cycle = Math.floor(t / d.cycleSec);
    // the help call is always up (it is what draws the golem in); the others take turns
    if (state !== 'invaded' && t - cycle * d.cycleSec >= d.showSec) return;
    out.push({ key: p.key, text: lines[hash(i, cycle) % lines.length], x: p.x, z: p.z, d: dist });
  });
  out.sort((a, b) => a.d - b.d || (a.key < b.key ? -1 : 1));
  if (out.length > d.maxShown) out.length = d.maxShown;
  return out;
}
