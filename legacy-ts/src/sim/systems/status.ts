// Statuses + skill zones (Aşama 13, R7; parameters src/data/status.json).
// Airborne (vertical arc as a visual `lift` only, optional horizontal launch that stops at
// obstacles / safe zones / the map edge; landing -> knocked down), knocked down, blind.
// Zones (Taş Tozu, Deprem): hit once on the cast tick, then every second.
import { STATUS } from '../data';
import { DT, TICK_RATE } from '../constants';
import type { Entity, StatusState } from '../entity';
import { quantize } from '../math';
import { zoneAt } from '../interact';
import type { World } from '../World';
import { dealDamage } from './combat';

export const secTicks = (sec = 0) => Math.max(1, Math.round(sec * TICK_RATE));

/** A skill zone: Taş Tozu follows its owner, Deprem stays where it was cast. Part of snapshots. */
export interface Zone {
  owner: number;
  team: number;
  skill: string;
  kind: 'dustField' | 'quake';
  x: number;
  z: number;
  r: number;
  follow: boolean;
  /** Ticks left / ticks to the next hit. */
  ticks: number;
  next: number;
  /** Raw damage per hit (attack × damageMult × rank). */
  damage: number;
  /** Owner's team inside: incoming damage × this (1 = none). */
  damageTaken: number;
  blindTicks: number;
  blindChance: number;
  downTicks: number;
  downChance: number;
}

const HIT_EVERY = TICK_RATE;

function st(e: Entity): StatusState {
  return (e.status ??= { air: 0, airTotal: 0, arc: 0, vx: 0, vz: 0, px: e.pos.x, pz: e.pos.z, down: 0, blind: 0 });
}
export const isAirborne = (e: Entity) => (e.status?.air ?? 0) > 0;
export const isDown = (e: Entity) => (e.status?.down ?? 0) > 0;
export const isBlind = (e: Entity) => (e.status?.blind ?? 0) > 0;
/** Airborne or knocked down: no walking, no attacking. */
export const isDisabled = (e: Entity) => isAirborne(e) || isDown(e);

function stop(e: Entity): void {
  e.attack.windupTicks = 0;
  e.move.dir.x = e.move.dir.z = 0;
}

/** Up into the air in place (Yer Vuruşu). Replaces a knockdown. */
export function setAirborne(world: World, e: Entity, ticks: number): void {
  const s = st(e);
  s.air = s.airTotal = ticks;
  s.arc = STATUS.airborne.arcHeight;
  s.vx = s.vz = 0;
  s.down = 0;
  stop(e);
  world.events.push({ type: 'status', id: e.id, status: 'air', x: e.pos.x, z: e.pos.z });
}

/** Thrown `dist` u along (dx, dz) (Kafa Darbesi on an airborne enemy): a new short flight. */
export function launch(world: World, e: Entity, dx: number, dz: number, dist: number): void {
  const s = st(e);
  const L = STATUS.launch;
  const len = Math.hypot(dx, dz) || 1;
  s.air = s.airTotal = secTicks(L.sec);
  s.arc = L.arcHeight;
  s.vx = quantize(((dx / len) * dist) / L.sec);
  s.vz = quantize(((dz / len) * dist) / L.sec);
  s.px = e.pos.x;
  s.pz = e.pos.z;
  s.down = 0;
  stop(e);
  world.events.push({ type: 'status', id: e.id, status: 'launch', x: e.pos.x, z: e.pos.z });
}

/** Knocked down (Deprem, landing). Airborne enemies finish the flight first. */
export function knockDown(world: World, e: Entity, ticks: number, announce = true): void {
  if (isAirborne(e)) return;
  const s = st(e);
  s.down = Math.max(s.down, ticks);
  stop(e);
  if (announce) world.events.push({ type: 'status', id: e.id, status: 'down', x: e.pos.x, z: e.pos.z });
}

/** Blind (Taş Tozu): no target; a ranged windup is dropped (it does not fire), a melee one will miss. */
export function blind(world: World, e: Entity, ticks: number): void {
  const s = st(e);
  s.blind = Math.max(s.blind, ticks);
  if (e.attack.kind === 'ranged') e.attack.windupTicks = 0;
  world.events.push({ type: 'status', id: e.id, status: 'blind', x: e.pos.x, z: e.pos.z });
}

/** Deterministic wander heading of a blind enemy (no RNG draw): changes every turnSec. */
export function blindHeading(e: Entity, tick: number): number {
  const k = Math.floor(tick / secTicks(STATUS.blind.turnSec));
  const h = (Math.imul(e.id, 73856093) ^ Math.imul(k + 1, 19349663)) >>> 0;
  return ((h % 6283) / 1000);
}

/** Zones whose owner-team protection covers this target: product of their damageTaken. */
export function zoneDamageTaken(world: World, target: Entity): number {
  let m = 1;
  for (const z of world.zones)
    if (z.team === target.team && z.damageTaken < 1 && Math.hypot(target.pos.x - z.x, target.pos.z - z.z) <= z.r) m *= z.damageTaken;
  return m;
}

/** Zones tick (hits), then status timers and launches. Runs after commands, before the AI. */
export function statusSystem(world: World): void {
  for (let i = 0; i < world.zones.length; i++) {
    const z = world.zones[i];
    const owner = world.get(z.owner);
    if (!owner || !world.isAlive(owner)) {
      world.zones.splice(i--, 1);
      continue;
    }
    if (z.follow) {
      z.x = owner.pos.x;
      z.z = owner.pos.z;
    }
    if (z.next <= 0) {
      z.next = HIT_EVERY;
      world.events.push({ type: 'zoneTick', skill: z.skill, kind: z.kind, x: z.x, z: z.z, radius: z.r });
      for (const o of world.entities.values()) {
        if (o.team === z.team || !world.isAlive(o) || o.kind === 'projectile') continue;
        if (Math.hypot(o.pos.x - z.x, o.pos.z - z.z) - o.radius > z.r) continue;
        if (z.damage > 0) dealDamage(world, owner, o, z.damage, 0);
        if (!world.isAlive(o)) continue;
        if (z.blindChance > 0 && world.rng.next() < z.blindChance) blind(world, o, z.blindTicks);
        if (z.downChance > 0 && world.rng.next() < z.downChance) knockDown(world, o, z.downTicks);
      }
    }
    z.next--;
    if (--z.ticks <= 0) world.zones.splice(i--, 1);
  }

  const zones = world.safeZones, lim = world.walkHalf > 0 ? world.walkHalf - 1 : Infinity;
  for (const e of world.entities.values()) {
    const s = e.status;
    if (!s) continue;
    if (e.deadTicks > 0) {
      e.status = undefined;
      e.lift = 0;
      continue;
    }
    if (s.air > 0) {
      if (s.vx !== 0 || s.vz !== 0) {
        const want = Math.hypot(s.vx, s.vz) * DT;
        // Collision pushed it back last tick (tree, house, wall): the throw ends there.
        if (s.air < s.airTotal && Math.hypot(e.pos.x - s.px, e.pos.z - s.pz) < want * STATUS.launch.blockedFrac) s.vx = s.vz = 0;
        else {
          const nx = e.pos.x + s.vx * DT, nz = e.pos.z + s.vz * DT;
          if (Math.abs(nx) > lim || Math.abs(nz) > lim || (zones.length && zoneAt(zones, nx, nz, e.radius) >= 0)) s.vx = s.vz = 0;
          else {
            s.px = e.pos.x;
            s.pz = e.pos.z;
            e.pos.x = quantize(nx);
            e.pos.z = quantize(nz);
          }
        }
      }
      s.air--;
      const k = 1 - s.air / s.airTotal;
      e.lift = quantize(4 * s.arc * k * (1 - k));
      if (s.air === 0) {
        e.lift = 0;
        s.vx = s.vz = 0;
        world.events.push({ type: 'land', id: e.id, x: e.pos.x, z: e.pos.z });
        knockDown(world, e, secTicks(STATUS.airborne.landDown), false);
      }
    } else if (s.down > 0) s.down--;
    if (s.blind > 0) s.blind--;
    if (s.air === 0 && s.down === 0 && s.blind === 0) {
      e.status = undefined;
      e.lift = 0;
    }
  }
}
