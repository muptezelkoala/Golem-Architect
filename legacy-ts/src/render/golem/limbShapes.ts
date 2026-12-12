import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { Rarity, SlotId } from '../../sim/data';
import { GOLD, STONE_COLORS } from './materials';
import { ring, rock, spike } from './rock';

/**
 * Procedural limb meshes. Every limb is built around its joint (origin):
 *  - head: sits on top of the neck joint
 *  - chest: centered on the torso, joints are offsets (see GOLEM_RIG)
 *  - arms: hang down from the shoulder joint
 *  - legs: hang down from the hip joint
 * Shapes come from limbs.json ("visual.shape"), so new limbs are data only.
 */
export interface LimbGeometry {
  stone: THREE.BufferGeometry;
  gold: THREE.BufferGeometry | null;
  glow: THREE.BufferGeometry | null;
  /** Points (limb space) where legendary embers should rise from. */
  emitters: THREE.Vector3[];
}

type V3 = [number, number, number];

interface Parts {
  stone: THREE.BufferGeometry[];
  gold: THREE.BufferGeometry[];
  glow: THREE.BufferGeometry[];
  emitters: THREE.Vector3[];
}

/** Joint positions relative to the golem root (feet on y = 0). */
export const GOLEM_RIG = {
  chest: new THREE.Vector3(0, 1.45, 0),
  neck: new THREE.Vector3(0, 2.0, 0),
  shoulderL: new THREE.Vector3(0.78, 1.78, 0),
  shoulderR: new THREE.Vector3(-0.78, 1.78, 0),
  hipL: new THREE.Vector3(0.3, 0.98, 0),
  hipR: new THREE.Vector3(-0.3, 0.98, 0),
};

function glowBox(size: V3, at: V3): THREE.BufferGeometry {
  const g = new THREE.BoxGeometry(...size).toNonIndexed();
  g.translate(...at);
  g.deleteAttribute('uv');
  return g;
}
function glowGem(r: number, at: V3): THREE.BufferGeometry {
  const g = new THREE.OctahedronGeometry(r, 0);
  g.translate(...at);
  g.deleteAttribute('uv');
  return g;
}

function head(shape: string, seed: number, c: THREE.Color, P: Parts, legendary: boolean): void {
  P.stone.push(rock(seed, { size: [0.5, 0.42, 0.46], at: [0, 0.3, 0], color: c, rough: 0.4, taper: 0.15 }));
  P.stone.push(rock(seed + 1, { size: [0.38, 0.16, 0.34], at: [0, 0.1, 0.04], color: c, detail: 0 })); // jaw
  P.glow.push(glowBox([0.3, 0.05, 0.05], [0, 0.32, 0.22])); // visor
  if (shape === 'horned') {
    P.stone.push(spike(seed, { length: 0.34, radius: 0.07, at: [0.2, 0.42, 0], rot: [0, 0, -0.7], color: c }));
    P.stone.push(spike(seed + 2, { length: 0.34, radius: 0.07, at: [-0.2, 0.42, 0], rot: [0, 0, 0.7], color: c }));
  } else if (shape === 'crest') {
    P.stone.push(rock(seed + 3, { size: [0.12, 0.3, 0.5], at: [0, 0.55, -0.04], color: c, detail: 0, rough: 0.6 }));
    P.glow.push(glowGem(0.06, [0, 0.47, 0.25]));
  } else if (shape === 'crown') {
    const g = legendary ? GOLD : c;
    P.gold.push(ring({ radius: 0.27, tube: 0.035, at: [0, 0.5, 0], color: g }));
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * Math.PI * 2;
      P.gold.push(spike(seed + i, { length: 0.16 + (i === 0 ? 0.08 : 0), radius: 0.045, at: [Math.sin(a) * 0.26, 0.5, Math.cos(a) * 0.26], color: g, sides: 4 }));
    }
    P.emitters.push(new THREE.Vector3(0, 0.62, 0));
  }
}

function chest(shape: string, seed: number, c: THREE.Color, P: Parts, legendary: boolean): void {
  const broad = shape !== 'barrel';
  P.stone.push(rock(seed, { size: [broad ? 1.05 : 0.9, 0.78, 0.66], at: [0, 0.1, 0], color: c, rough: 0.35, taper: 0.25 }));
  P.stone.push(rock(seed + 1, { size: [0.62, 0.36, 0.5], at: [0, -0.42, 0], color: c, rough: 0.5, detail: 0 })); // belly
  if (broad) {
    P.stone.push(rock(seed + 2, { size: [0.42, 0.34, 0.5], at: [0.52, 0.36, 0], color: c, rough: 0.5 }));
    P.stone.push(rock(seed + 3, { size: [0.42, 0.34, 0.5], at: [-0.52, 0.36, 0], color: c, rough: 0.5 }));
  }
  if (shape === 'fortress') {
    const g = legendary ? GOLD : c;
    for (let i = -2; i <= 2; i++) P.gold.push(rock(seed + 10 + i, { size: [0.14, 0.14, 0.14], at: [i * 0.2, 0.55, -0.08], color: g, detail: 0, rough: 0.1 }));
    P.gold.push(ring({ radius: 0.42, tube: 0.04, at: [0, -0.18, 0], color: g }));
    P.emitters.push(new THREE.Vector3(0.5, 0.6, 0), new THREE.Vector3(-0.5, 0.6, 0));
  }
  // Golem core in the chest.
  P.glow.push(glowGem(0.13, [0, 0.14, 0.33]));
}

function arm(shape: string, seed: number, c: THREE.Color, P: Parts, side: 1 | -1, legendary: boolean): void {
  const s = side;
  P.stone.push(rock(seed, { size: [0.32, 0.5, 0.32], at: [0.04 * s, -0.3, 0], color: c, rough: 0.4 }));
  P.stone.push(rock(seed + 1, { size: [0.34, 0.5, 0.34], at: [0.06 * s, -0.84, 0.02], color: c, rough: 0.4, taper: -0.2 }));
  P.glow.push(glowGem(0.07, [0.05 * s, -0.58, 0.05])); // elbow joint
  if (shape === 'hammer') {
    P.stone.push(rock(seed + 2, { size: [0.62, 0.42, 0.52], at: [0.06 * s, -1.28, 0.04], color: c, rough: 0.3 }));
    if (legendary) {
      P.gold.push(ring({ radius: 0.3, tube: 0.04, at: [0.06 * s, -1.12, 0.04], color: GOLD }));
      P.gold.push(ring({ radius: 0.3, tube: 0.04, at: [0.06 * s, -1.44, 0.04], color: GOLD }));
      P.emitters.push(new THREE.Vector3(0.06 * s, -1.28, 0.04));
    }
  } else if (shape === 'claw') {
    P.stone.push(rock(seed + 2, { size: [0.4, 0.3, 0.4], at: [0.06 * s, -1.2, 0.04], color: c }));
    for (let i = -1; i <= 1; i++) {
      P.stone.push(spike(seed + 5 + i, { length: 0.32, radius: 0.06, at: [0.06 * s + i * 0.12, -1.3, 0.12], rot: [Math.PI - 0.5, 0, i * 0.2], color: c, sides: 4 }));
    }
  } else if (shape === 'shield') {
    P.stone.push(rock(seed + 2, { size: [0.36, 0.3, 0.36], at: [0.06 * s, -1.2, 0.04], color: c }));
    P.stone.push(rock(seed + 3, { size: [0.14, 0.9, 0.7], at: [0.3 * s, -0.95, 0.08], color: c, rough: 0.2, detail: 0 }));
    if (legendary) {
      P.gold.push(rock(seed + 4, { size: [0.06, 0.94, 0.12], at: [0.38 * s, -0.95, 0.08], color: GOLD, rough: 0.05, detail: 0 }));
      P.emitters.push(new THREE.Vector3(0.36 * s, -0.7, 0.1));
    }
    P.glow.push(glowGem(0.08, [0.38 * s, -0.95, 0.08]));
  } else {
    // club: plain fist
    P.stone.push(rock(seed + 2, { size: [0.44, 0.36, 0.42], at: [0.06 * s, -1.22, 0.04], color: c }));
  }
}

function leg(shape: string, seed: number, c: THREE.Color, P: Parts, side: 1 | -1, legendary: boolean): void {
  const s = side;
  const thin = shape === 'strider' ? 0.85 : 1;
  P.stone.push(rock(seed, { size: [0.36 * thin, 0.42, 0.36 * thin], at: [0.02 * s, -0.24, 0], color: c, rough: 0.4 }));
  P.stone.push(rock(seed + 1, { size: [0.34 * thin, 0.38, 0.34 * thin], at: [0.03 * s, -0.62, 0], color: c, rough: 0.4, taper: -0.2 }));
  P.stone.push(rock(seed + 2, { size: [0.36, 0.16, 0.5], at: [0.03 * s, -0.9, 0.07], color: c, rough: 0.3, detail: 0 })); // foot
  P.glow.push(glowGem(0.06, [0.03 * s, -0.44, 0.1])); // knee
  if (shape === 'strider') {
    P.stone.push(spike(seed + 3, { length: 0.22, radius: 0.06, at: [0.03 * s, -0.42, 0.12], rot: [1.2, 0, 0], color: legendary ? GOLD : c, sides: 4 }));
    if (legendary) {
      P.gold.push(ring({ radius: 0.2, tube: 0.03, at: [0.03 * s, -0.74, 0], color: GOLD }));
      P.emitters.push(new THREE.Vector3(0.03 * s, -0.9, 0.07));
    }
  }
}

const cache = new Map<string, LimbGeometry>();

/** Builds (and caches) the geometry for one limb. */
export function buildLimb(slot: SlotId, shape: string, seed: number, rarity: Rarity): LimbGeometry {
  const key = `${slot}|${shape}|${seed}|${rarity}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const c = new THREE.Color(STONE_COLORS[rarity]);
  const P: Parts = { stone: [], gold: [], glow: [], emitters: [] };
  const leg_ = rarity === 'legendary';
  switch (slot) {
    case 'head': head(shape, seed, c, P, leg_); break;
    case 'chest': chest(shape, seed, c, P, leg_); break;
    case 'arm_l': arm(shape, seed, c, P, 1, leg_); break;
    case 'arm_r': arm(shape, seed, c, P, -1, leg_); break;
    case 'leg_l': leg(shape, seed, c, P, 1, leg_); break;
    case 'leg_r': leg(shape, seed, c, P, -1, leg_); break;
  }
  const geo: LimbGeometry = {
    stone: mergeGeometries(P.stone)!,
    gold: P.gold.length ? mergeGeometries(P.gold) : null,
    glow: P.glow.length ? mergeGeometries(P.glow.map((g) => (g.index ? g.toNonIndexed() : g))) : null,
    emitters: P.emitters,
  };
  for (const g of [...P.stone, ...P.gold]) g.dispose();
  cache.set(key, geo);
  return geo;
}
