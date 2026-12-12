/**
 * Speech bubbles (R2/R3, Aşama 15; Aşama 18: no loop), pure + deterministic.
 * (a) First sight: each speaker says ONE line per village state, the first time the golem comes within
 *     range (invaded: help lines from helpRadius; later states thanks / repairing / repaired lines).
 *     The flags ("speaker|state") are saved (story.bubbles).
 * (b) Ambient: rare, one at a time, global cooldown (>= 240 s), golem within `ambient.radius` of a
 *     person, no window / dialog open; line from the small `lines.ambient` pool.
 * Data: src/data/bubbles.json.
 */
import bubblesJson from '../data/bubbles.json';
import type { VillageProgress } from '../sim/data';
import type { Placed } from './villagers';

export interface BubblesData {
  maxShown: number;
  helpRadius: number;
  thanksRadius: number;
  showSec: number;
  heightAboveGround: number;
  ambient: { cooldownSec: number; radius: number; showSec: number };
  lines: { help: string[]; thanks: string[]; repairing: string[]; repaired: string[]; ambient: string[] };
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

/** First-sight line category for a village state. */
export function bubbleLines(state: VillageProgress, d: BubblesData = BUBBLES): string[] {
  return state === 'invaded' ? d.lines.help : state === 'cleared' ? d.lines.thanks : state === 'repairing' ? d.lines.repairing : d.lines.repaired;
}

interface Active {
  key: string;
  text: string;
  until: number;
}

/** Decides which bubbles are up. Time = play seconds (the caller's clock). */
export class BubbleDirector {
  private readonly seen: Set<string>;
  private active: Active[] = [];
  private ambientAt = -1;
  private ambientN = 0;
  /** Saved-flag changes since the last `takeDirty()`. */
  private dirty = false;

  constructor(seen: Iterable<string> = [], private readonly d: BubblesData = BUBBLES) {
    this.seen = new Set(seen);
  }

  /** Flags for the save. */
  flags(): string[] {
    return [...this.seen];
  }

  takeDirty(): boolean {
    const v = this.dirty;
    this.dirty = false;
    return v;
  }

  /** `quiet`: no window / dialog open. */
  update(people: readonly Placed[], state: VillageProgress, gx: number, gz: number, t: number, quiet: boolean): Bubble[] {
    const d = this.d;
    this.active = this.active.filter((a) => a.until > t);
    const lines = bubbleLines(state, d);
    const r = state === 'invaded' ? d.helpRadius : d.thanksRadius;
    people.forEach((p, i) => {
      if (!p.visible || !lines.length) return;
      if (state === 'invaded' && !p.key.startsWith('npc:')) return; // villagers are inside their houses
      const flag = `${p.key}|${state}`;
      if (this.seen.has(flag) || this.active.length >= d.maxShown) return;
      if (Math.hypot(p.x - gx, p.z - gz) > r) return;
      this.seen.add(flag);
      this.dirty = true;
      this.active.push({ key: p.key, text: lines[hash(i, state.length) % lines.length], until: t + d.showSec });
    });
    // Ambient: one at a time, after the global cooldown, golem near a person, nothing open.
    if (this.ambientAt < 0) this.ambientAt = t + d.ambient.cooldownSec;
    if (state !== 'invaded' && quiet && this.active.length === 0 && t >= this.ambientAt) {
      let best = -1, bd = d.ambient.radius;
      people.forEach((p, i) => {
        if (!p.visible) return;
        const dist = Math.hypot(p.x - gx, p.z - gz);
        if (dist <= bd) (bd = dist), (best = i);
      });
      if (best >= 0 && d.lines.ambient.length) {
        this.active.push({ key: people[best].key, text: d.lines.ambient[hash(best, this.ambientN++) % d.lines.ambient.length], until: t + d.ambient.showSec });
        this.ambientAt = t + d.ambient.cooldownSec;
      }
    }
    const out: Bubble[] = [];
    for (const a of this.active) {
      const p = people.find((q) => q.key === a.key);
      if (p?.visible) out.push({ key: a.key, text: a.text, x: p.x, z: p.z, d: Math.hypot(p.x - gx, p.z - gz) });
    }
    return out;
  }
}
